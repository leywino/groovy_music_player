import 'package:drift/drift.dart';

import '../core/db/groovy_database.dart';
import '../domain/models.dart';

class PlaylistRepository {
  PlaylistRepository(this._db);
  final GroovyDatabase _db;

  Stream<List<Playlist>> watchPlaylists() {
    return _db
        .customSelect(
          '''
          SELECT p.*, 
                 (SELECT COUNT(*) FROM playlist_items i WHERE i.playlist_id = p.id) AS track_count
          FROM playlists p
          ORDER BY p.is_smart DESC, p.updated_at DESC
          ''',
          readsFrom: {_db.playlists, _db.playlistItems},
        )
        .watch()
        .map(
          (rows) => rows.map((row) {
            final art = row.readNullable<String>('artwork_key');
            return Playlist(
              id: row.read<int>('id'),
              name: row.read<String>('name'),
              description: row.read<String>('description'),
              isSmart: row.read<bool>('is_smart'),
              rules: SmartRules.decode(row.readNullable<String>('rules_json')),
              artworkKey: art != null && art.isNotEmpty ? art : null,
              trackCount: row.read<int>('track_count'),
              updatedAt: DateTime.fromMillisecondsSinceEpoch(
                row.read<int>('updated_at'),
              ),
            );
          }).toList(),
        );
  }

  Future<Playlist?> byId(int id) async {
    final row = await (_db.select(
      _db.playlists,
    )..where((p) => p.id.equals(id))).getSingleOrNull();
    if (row == null) return null;
    final count =
        await (_db.selectOnly(_db.playlistItems)
              ..addColumns([_db.playlistItems.id.count()])
              ..where(_db.playlistItems.playlistId.equals(id)))
            .map((r) => r.read(_db.playlistItems.id.count()) ?? 0)
            .getSingle();
    return Playlist(
      id: row.id,
      name: row.name,
      description: row.description,
      isSmart: row.isSmart,
      rules: SmartRules.decode(row.rulesJson),
      artworkKey: row.artworkKey,
      trackCount: count,
      updatedAt: DateTime.fromMillisecondsSinceEpoch(row.updatedAt),
    );
  }

  Future<int> create({
    required String name,
    String description = '',
    bool smart = false,
    SmartRules? rules,
  }) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    return _db
        .into(_db.playlists)
        .insert(
          PlaylistsCompanion.insert(
            name: name.trim(),
            description: Value(description.trim()),
            isSmart: Value(smart),
            rulesJson: Value(rules?.encode()),
            createdAt: now,
            updatedAt: now,
          ),
        );
  }

  Future<void> rename(int id, String name) async {
    await (_db.update(_db.playlists)..where((p) => p.id.equals(id))).write(
      PlaylistsCompanion(
        name: Value(name.trim()),
        updatedAt: Value(DateTime.now().millisecondsSinceEpoch),
      ),
    );
  }

  Future<void> updateSmartRules(int id, SmartRules rules) async {
    await (_db.update(_db.playlists)..where((p) => p.id.equals(id))).write(
      PlaylistsCompanion(
        rulesJson: Value(rules.encode()),
        updatedAt: Value(DateTime.now().millisecondsSinceEpoch),
      ),
    );
  }

  Future<void> delete(int id) async {
    await (_db.delete(_db.playlists)..where((p) => p.id.equals(id))).go();
  }

  Future<void> setArtwork(int id, String? key) async {
    await (_db.update(_db.playlists)..where((p) => p.id.equals(id))).write(
      PlaylistsCompanion(artworkKey: Value(key)),
    );
  }

  Future<void> addTracks(int playlistId, List<int> trackIds) async {
    if (trackIds.isEmpty) return;
    await _db.transaction(() async {
      final maxPosition = await _db
          .customSelect(
            'SELECT COALESCE(MAX(position), -1) AS m FROM playlist_items WHERE playlist_id = ?',
            variables: [Variable<int>(playlistId)],
          )
          .map((r) => r.read<int>('m'))
          .getSingle();
      var position = maxPosition + 1;
      final now = DateTime.now().millisecondsSinceEpoch;
      for (final trackId in trackIds) {
        await _db
            .into(_db.playlistItems)
            .insert(
              PlaylistItemsCompanion.insert(
                playlistId: playlistId,
                trackId: trackId,
                position: position++,
                addedAt: now,
              ),
              mode: InsertMode.insertOrIgnore,
            );
      }
      await _touch(playlistId);
    });
  }

  Future<void> removeTrack(int playlistId, int trackId) async {
    await _db.transaction(() async {
      await (_db.delete(_db.playlistItems)..where(
            (i) => i.playlistId.equals(playlistId) & i.trackId.equals(trackId),
          ))
          .go();
      await _normalize(playlistId);
      await _touch(playlistId);
    });
  }

  Future<void> removeAt(int playlistId, int position) async {
    await _db.transaction(() async {
      await (_db.delete(_db.playlistItems)..where(
            (i) =>
                i.playlistId.equals(playlistId) & i.position.equals(position),
          ))
          .go();
      await _normalize(playlistId);
      await _touch(playlistId);
    });
  }

  Future<void> reorder(int playlistId, int oldIndex, int newIndex) async {
    if (oldIndex == newIndex) return;
    await _db.transaction(() async {
      final rows =
          await (_db.select(_db.playlistItems)
                ..where((i) => i.playlistId.equals(playlistId))
                ..orderBy([(i) => OrderingTerm.asc(i.position)]))
              .get();
      if (oldIndex < 0 || oldIndex >= rows.length) return;
      final moving = rows.removeAt(oldIndex);
      final target = newIndex.clamp(0, rows.length);
      rows.insert(target, moving);
      for (var i = 0; i < rows.length; i++) {
        await (_db.update(_db.playlistItems)
              ..where((x) => x.id.equals(rows[i].id)))
            .write(PlaylistItemsCompanion(position: Value(i)));
      }
      await _touch(playlistId);
    });
  }

  Future<void> clear(int playlistId) async {
    await (_db.delete(
      _db.playlistItems,
    )..where((i) => i.playlistId.equals(playlistId))).go();
    await _touch(playlistId);
  }

  /// Playlist tracks joined with their live library metadata.
  Stream<List<Track>> watchTracks(int playlistId) {
    return _db
        .customSelect(
          '''
      SELECT t.* FROM playlist_items i
      JOIN tracks t ON t.id = i.track_id
      WHERE i.playlist_id = ? AND t.is_missing = 0
      ORDER BY i.position ASC
      ''',
          variables: [Variable<int>(playlistId)],
          readsFrom: {_db.playlistItems, _db.tracks},
        )
        .watch()
        .map((rows) => rows.map((row) => Track.fromRow(_toRow(row))).toList());
  }

  Future<List<Track>> tracks(int playlistId) async {
    final rows = await _db
        .customSelect(
          '''
      SELECT t.* FROM playlist_items i
      JOIN tracks t ON t.id = i.track_id
      WHERE i.playlist_id = ? AND t.is_missing = 0
      ORDER BY i.position ASC
      ''',
          variables: [Variable<int>(playlistId)],
          readsFrom: {_db.playlistItems, _db.tracks},
        )
        .get();
    return rows.map((row) => Track.fromRow(_toRow(row))).toList();
  }

  /// Number of playlist entries whose files are currently unavailable.
  Stream<int> watchMissingCount(int playlistId) {
    return _db
        .customSelect(
          '''
      SELECT COUNT(*) AS n FROM playlist_items i
      JOIN tracks t ON t.id = i.track_id
      WHERE i.playlist_id = ? AND t.is_missing = 1
      ''',
          variables: [Variable<int>(playlistId)],
          readsFrom: {_db.playlistItems, _db.tracks},
        )
        .watchSingle()
        .map((row) => row.read<int>('n'));
  }

  Future<int> removeMissing(int playlistId) async {
    final missing = await _db
        .customSelect(
          '''
      SELECT t.id AS id FROM playlist_items i
      JOIN tracks t ON t.id = i.track_id
      WHERE i.playlist_id = ? AND t.is_missing = 1
      ''',
          variables: [Variable<int>(playlistId)],
          readsFrom: {_db.playlistItems, _db.tracks},
        )
        .get();
    final ids = missing.map((row) => row.read<int>('id')).toList();
    if (ids.isEmpty) return 0;
    await (_db.delete(_db.playlistItems)
          ..where((i) => i.playlistId.equals(playlistId) & i.trackId.isIn(ids)))
        .go();
    await _normalize(playlistId);
    await _touch(playlistId);
    return ids.length;
  }

  TrackRow _toRow(QueryRow row) {
    return TrackRow(
      id: row.read<int>('id'),
      path: row.read<String>('path'),
      filePath: row.read<String>('file_path'),
      mediaStoreId: row.readNullable<int>('media_store_id'),
      title: row.read<String>('title'),
      album: row.read<String>('album'),
      albumKey: row.read<String>('album_key'),
      albumArtist: row.read<String>('album_artist'),
      artist: row.read<String>('artist'),
      artistKey: row.read<String>('artist_key'),
      genre: row.read<String>('genre'),
      folderKey: row.read<String>('folder_key'),
      folderPath: row.read<String>('folder_path'),
      trackNumber: row.read<int>('track_number'),
      discNumber: row.read<int>('disc_number'),
      durationMs: row.read<int>('duration_ms'),
      year: row.read<int>('year'),
      bitrate: row.read<int>('bitrate'),
      sampleRate: row.read<int>('sample_rate'),
      channels: row.read<int>('channels'),
      format: row.read<String>('format'),
      sizeBytes: row.read<int>('size_bytes'),
      dateAdded: row.read<int>('date_added'),
      dateModified: row.read<int>('date_modified'),
      artworkKey: row.readNullable<String>('artwork_key'),
      searchText: row.read<String>('search_text'),
      isFavorite: row.read<bool>('is_favorite'),
      rating: row.read<int>('rating'),
      playCount: row.read<int>('play_count'),
      skipCount: row.read<int>('skip_count'),
      lastPlayedAt: row.readNullable<int>('last_played_at'),
      replayGainTrack: row.readNullable<double>('replay_gain_track'),
      replayGainAlbum: row.readNullable<double>('replay_gain_album'),
      duplicateKey: row.readNullable<String>('duplicate_key'),
      isMissing: row.read<bool>('is_missing'),
      lyrics: row.readNullable<String>('lyrics'),
    );
  }

  Future<void> _touch(int playlistId) async {
    await (_db.update(
      _db.playlists,
    )..where((p) => p.id.equals(playlistId))).write(
      PlaylistsCompanion(
        updatedAt: Value(DateTime.now().millisecondsSinceEpoch),
      ),
    );
  }

  Future<void> _normalize(int playlistId) async {
    final rows =
        await (_db.select(_db.playlistItems)
              ..where((i) => i.playlistId.equals(playlistId))
              ..orderBy([(i) => OrderingTerm.asc(i.position)]))
            .get();
    for (var i = 0; i < rows.length; i++) {
      await (_db.update(_db.playlistItems)
            ..where((x) => x.id.equals(rows[i].id)))
          .write(PlaylistItemsCompanion(position: Value(i)));
    }
  }

  Future<void> reorderByTrackIds(
    int playlistId,
    List<int> orderedTrackIds,
  ) async {
    await _db.transaction(() async {
      for (var i = 0; i < orderedTrackIds.length; i++) {
        await (_db.update(_db.playlistItems)..where(
              (x) =>
                  x.playlistId.equals(playlistId) &
                  x.trackId.equals(orderedTrackIds[i]),
            ))
            .write(PlaylistItemsCompanion(position: Value(i)));
      }
      await _touch(playlistId);
    });
  }
}
