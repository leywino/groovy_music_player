import 'dart:math' as math;

import 'package:collection/collection.dart';
import 'package:drift/drift.dart';

import '../core/db/groovy_database.dart';
import '../core/utils/fuzzy.dart';
import '../domain/models.dart';

class GenreCount {
  const GenreCount(this.name, this.count);
  final String name;
  final int count;
}

class FolderCount {
  const FolderCount(this.path, this.count);
  final String path;
  final int count;
}

class DuplicateGroup {
  const DuplicateGroup(this.key, this.tracks);
  final String key;
  final List<Track> tracks;
}

class LibraryStats {
  const LibraryStats({
    required this.trackCount,
    required this.albumCount,
    required this.artistCount,
    required this.favoriteCount,
    required this.totalDuration,
    required this.totalBytes,
    required this.playCount,
    required this.listeningTime,
  });
  final int trackCount;
  final int albumCount;
  final int artistCount;
  final int favoriteCount;
  final Duration totalDuration;
  final int totalBytes;
  final int playCount;
  final Duration listeningTime;
}

class LibraryRepository {
  LibraryRepository(this._db);
  final GroovyDatabase _db;

  SimpleSelectStatement<$TracksTable, TrackRow> _base() {
    return _db.select(_db.tracks)..where((t) => t.isMissing.equals(false));
  }

  void _sort(
    SimpleSelectStatement<$TracksTable, TrackRow> query,
    TrackSort sort,
    bool descending,
  ) {
    final mode = descending ? OrderingMode.desc : OrderingMode.asc;
    switch (sort) {
      case TrackSort.title:
        query.orderBy([(t) => OrderingTerm(expression: t.title, mode: mode)]);
      case TrackSort.artist:
        query.orderBy([
          (t) => OrderingTerm(expression: t.artist, mode: mode),
          (t) => OrderingTerm.asc(t.album),
          (t) => OrderingTerm.asc(t.discNumber),
          (t) => OrderingTerm.asc(t.trackNumber),
        ]);
      case TrackSort.album:
        query.orderBy([
          (t) => OrderingTerm(expression: t.album, mode: mode),
          (t) => OrderingTerm.asc(t.discNumber),
          (t) => OrderingTerm.asc(t.trackNumber),
        ]);
      case TrackSort.dateAdded:
        query.orderBy([
          (t) => OrderingTerm(expression: t.dateAdded, mode: mode),
        ]);
      case TrackSort.duration:
        query.orderBy([
          (t) => OrderingTerm(expression: t.durationMs, mode: mode),
        ]);
      case TrackSort.playCount:
        query.orderBy([
          (t) => OrderingTerm(expression: t.playCount, mode: mode),
          (t) => OrderingTerm.asc(t.title),
        ]);
    }
  }

  Stream<List<Track>> watchTracks({
    TrackSort sort = TrackSort.title,
    bool descending = false,
    bool favoritesOnly = false,
    int? limit,
  }) {
    final query = _base();
    if (favoritesOnly) {
      query.where((t) => t.isFavorite.equals(true));
    }
    _sort(query, sort, descending);
    if (limit != null) query.limit(limit);
    return query.watch().map((rows) => rows.map(Track.fromRow).toList());
  }

  Future<List<Track>> tracksForAlbum(String albumKey) async {
    final rows =
        await (_base()
              ..where((t) => t.albumKey.equals(albumKey))
              ..orderBy([
                (t) => OrderingTerm.asc(t.discNumber),
                (t) => OrderingTerm.asc(t.trackNumber),
                (t) => OrderingTerm.asc(t.title),
              ]))
            .get();
    return rows.map(Track.fromRow).toList();
  }

  Future<List<Track>> tracksForArtist(String artistKey) async {
    final rows =
        await (_base()
              ..where((t) => t.artistKey.equals(artistKey))
              ..orderBy([
                (t) => OrderingTerm.asc(t.album),
                (t) => OrderingTerm.asc(t.discNumber),
                (t) => OrderingTerm.asc(t.trackNumber),
              ]))
            .get();
    return rows.map(Track.fromRow).toList();
  }

  Stream<List<Track>> watchTracksForArtist(String artistKey) {
    final query = _base()
      ..where((t) => t.artistKey.equals(artistKey))
      ..orderBy([
        (t) => OrderingTerm.asc(t.album),
        (t) => OrderingTerm.asc(t.discNumber),
        (t) => OrderingTerm.asc(t.trackNumber),
      ]);
    return query.watch().map((rows) => rows.map(Track.fromRow).toList());
  }

  Stream<List<Track>> watchTracksForAlbum(String albumKey) {
    final query = _base()
      ..where((t) => t.albumKey.equals(albumKey))
      ..orderBy([
        (t) => OrderingTerm.asc(t.discNumber),
        (t) => OrderingTerm.asc(t.trackNumber),
        (t) => OrderingTerm.asc(t.title),
      ]);
    return query.watch().map((rows) => rows.map(Track.fromRow).toList());
  }

  Future<List<Track>> tracksForGenre(String genre) async {
    final rows =
        await (_base()
              ..where((t) => t.genre.equals(genre))
              ..orderBy([(t) => OrderingTerm.asc(t.title)]))
            .get();
    return rows.map(Track.fromRow).toList();
  }

  Future<List<Track>> tracksForFolder(String folder) async {
    final rows =
        await (_base()
              ..where((t) => t.folderPath.equals(folder))
              ..orderBy([(t) => OrderingTerm.asc(t.title)]))
            .get();
    return rows.map(Track.fromRow).toList();
  }

  Future<Track?> byId(int id) async {
    final row = await (_db.select(
      _db.tracks,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
    return row == null ? null : Track.fromRow(row);
  }

  Future<List<Track>> byIds(List<int> ids) async {
    if (ids.isEmpty) return <Track>[];
    final rows = await (_db.select(
      _db.tracks,
    )..where((t) => t.id.isIn(ids))).get();
    final map = {for (final row in rows) row.id: Track.fromRow(row)};
    return [
      for (final id in ids)
        if (map[id] != null) map[id]!,
    ];
  }

  Future<List<Track>> allTracks() async {
    final rows = await (_db.select(
      _db.tracks,
    )..where((t) => t.isMissing.equals(false))).get();
    return rows.map(Track.fromRow).toList();
  }

  Stream<List<Album>> watchAlbums({String? artistKey}) {
    final artistFilter = artistKey == null ? '' : 'AND artist_key = ?';
    return _db
        .customSelect(
          '''
          SELECT album_key, album, album_artist, MAX(year) AS year,
                 COUNT(*) AS track_count, SUM(duration_ms) AS duration,
                 MAX(artwork_key) AS artwork_key
          FROM tracks
          WHERE is_missing = 0 AND album != '' $artistFilter
          GROUP BY album_key
          ORDER BY album COLLATE NOCASE
          ''',
          variables: [if (artistKey != null) Variable<String>(artistKey)],
          readsFrom: {_db.tracks},
        )
        .watch()
        .map(
          (rows) => rows.map((row) {
            final art = row.readNullable<String>('artwork_key');
            return Album(
              key: row.read<String>('album_key'),
              title: row.read<String>('album'),
              albumArtist: row.read<String>('album_artist'),
              year: row.read<int>('year'),
              trackCount: row.read<int>('track_count'),
              duration: Duration(milliseconds: row.read<int>('duration')),
              artworkKey: art != null && art.isNotEmpty ? art : null,
            );
          }).toList(),
        );
  }

  Stream<List<Artist>> watchArtists() {
    return _db
        .customSelect(
          '''
          SELECT artist_key, artist, COUNT(DISTINCT album_key) AS album_count,
                 COUNT(*) AS track_count, MAX(artwork_key) AS artwork_key
          FROM tracks
          WHERE is_missing = 0 AND artist != ''
          GROUP BY artist_key
          ORDER BY artist COLLATE NOCASE
          ''',
          readsFrom: {_db.tracks},
        )
        .watch()
        .map(
          (rows) => rows.map((row) {
            final art = row.readNullable<String>('artwork_key');
            return Artist(
              key: row.read<String>('artist_key'),
              name: row.read<String>('artist'),
              albumCount: row.read<int>('album_count'),
              trackCount: row.read<int>('track_count'),
              artworkKey: art != null && art.isNotEmpty ? art : null,
            );
          }).toList(),
        );
  }

  Future<Artist?> artist(String key) async {
    final row = await _db
        .customSelect(
          '''
      SELECT artist_key, artist, COUNT(DISTINCT album_key) AS album_count,
             COUNT(*) AS track_count, MAX(artwork_key) AS artwork_key
      FROM tracks
      WHERE is_missing = 0 AND artist_key = ?
      GROUP BY artist_key
      ''',
          variables: [Variable<String>(key)],
        )
        .getSingleOrNull();
    if (row == null) return null;
    final art = row.readNullable<String>('artwork_key');
    return Artist(
      key: row.read<String>('artist_key'),
      name: row.read<String>('artist'),
      albumCount: row.read<int>('album_count'),
      trackCount: row.read<int>('track_count'),
      artworkKey: art != null && art.isNotEmpty ? art : null,
    );
  }

  Future<Album?> album(String key) async {
    final row = await _db
        .customSelect(
          '''
      SELECT album_key, album, album_artist, MAX(year) AS year,
             COUNT(*) AS track_count, SUM(duration_ms) AS duration,
             MAX(artwork_key) AS artwork_key
      FROM tracks WHERE album_key = ?
      GROUP BY album_key
      ''',
          variables: [Variable<String>(key)],
        )
        .getSingleOrNull();
    if (row == null) return null;
    final art = row.readNullable<String>('artwork_key');
    return Album(
      key: row.read<String>('album_key'),
      title: row.read<String>('album'),
      albumArtist: row.read<String>('album_artist'),
      year: row.read<int>('year'),
      trackCount: row.read<int>('track_count'),
      duration: Duration(milliseconds: row.read<int>('duration')),
      artworkKey: art != null && art.isNotEmpty ? art : null,
    );
  }

  Stream<List<GenreCount>> watchGenres() {
    return _db
        .customSelect(
          '''
          SELECT genre, COUNT(*) AS c FROM tracks
          WHERE is_missing = 0 AND genre != ''
          GROUP BY genre ORDER BY genre COLLATE NOCASE
          ''',
          readsFrom: {_db.tracks},
        )
        .watch()
        .map(
          (rows) => rows
              .map((r) => GenreCount(r.read<String>('genre'), r.read<int>('c')))
              .toList(),
        );
  }

  Stream<List<FolderCount>> watchFolders() {
    return _db
        .customSelect(
          '''
          SELECT folder_path, COUNT(*) AS c FROM tracks
          WHERE is_missing = 0 AND folder_path != ''
          GROUP BY folder_path ORDER BY folder_path COLLATE NOCASE
          ''',
          readsFrom: {_db.tracks},
        )
        .watch()
        .map(
          (rows) => rows
              .map(
                (r) => FolderCount(
                  r.read<String>('folder_path'),
                  r.read<int>('c'),
                ),
              )
              .toList(),
        );
  }

  Stream<List<Track>> watchRecentlyAdded({int limit = 20}) {
    final query = _base()
      ..orderBy([(t) => OrderingTerm.desc(t.dateAdded)])
      ..limit(limit);
    return query.watch().map((rows) => rows.map(Track.fromRow).toList());
  }

  Stream<List<Track>> watchRecentlyPlayed({int limit = 20}) {
    final query = _base()
      ..where((t) => t.lastPlayedAt.isNotNull())
      ..orderBy([(t) => OrderingTerm.desc(t.lastPlayedAt)])
      ..limit(limit);
    return query.watch().map((rows) => rows.map(Track.fromRow).toList());
  }

  Stream<List<Track>> watchMostPlayed({int limit = 20}) {
    final query = _base()
      ..where((t) => t.playCount.isBiggerThanValue(0))
      ..orderBy([
        (t) => OrderingTerm.desc(t.playCount),
        (t) => OrderingTerm.asc(t.title),
      ])
      ..limit(limit);
    return query.watch().map((rows) => rows.map(Track.fromRow).toList());
  }

  Stream<List<Track>> watchFavoriteTracks({int limit = 50}) {
    final query = _base()
      ..where((t) => t.isFavorite.equals(true))
      ..orderBy([(t) => OrderingTerm.asc(t.title)])
      ..limit(limit);
    return query.watch().map((rows) => rows.map(Track.fromRow).toList());
  }

  Future<List<Track>> search(String raw, {int limit = 300}) async {
    final queryText = raw.trim().toLowerCase();
    if (queryText.isEmpty) return const [];
    final tokens = queryText
        .split(RegExp(r'\s+'))
        .where((t) => t.isNotEmpty)
        .toList();

    var statement = _db.select(_db.tracks)
      ..where((t) => t.isMissing.equals(false));
    for (final token in tokens) {
      final pattern = '%${token.replaceAll('%', '')}%';
      statement = statement..where((t) => t.searchText.like(pattern));
    }
    var rows = [...await (statement..limit(limit)).get()];

    // Typo tolerance: if strict matching found little, fall back to fuzzy
    // scoring over a bounded projection of the library.
    if (rows.length < 5 && queryText.length >= 3) {
      final projection =
          await (_db.selectOnly(_db.tracks)
                ..addColumns([
                  _db.tracks.id,
                  _db.tracks.title,
                  _db.tracks.artist,
                  _db.tracks.album,
                ])
                ..where(_db.tracks.isMissing.equals(false))
                ..limit(5000))
              .get();
      final scored = <(double, int)>[];
      for (final row in projection) {
        final title = row.read(_db.tracks.title) ?? '';
        final artist = row.read(_db.tracks.artist) ?? '';
        final album = row.read(_db.tracks.album) ?? '';
        final score = math.max(
          fuzzyScore(queryText, title),
          math.max(
            fuzzyScore(queryText, artist) * 0.9,
            fuzzyScore(queryText, album) * 0.8,
          ),
        );
        if (score > 0.25) scored.add((score, row.read(_db.tracks.id)!));
      }
      scored.sort((a, b) => b.$1.compareTo(a.$1));
      // Keep strict hits even when the fuzzy projection is capped.
      final known = rows.map((row) => row.id).toSet();
      final ids = [
        for (final entry in scored.take(limit))
          if (known.add(entry.$2)) entry.$2,
      ];
      rows = [...rows, ...await byIdsAsRows(ids)];
    }
    scoredSort(rows, queryText);
    return rows.map(Track.fromRow).toList();
  }

  Future<List<TrackRow>> byIdsAsRows(List<int> ids) async {
    if (ids.isEmpty) return <TrackRow>[];
    final rows = await (_db.select(
      _db.tracks,
    )..where((t) => t.id.isIn(ids))).get();
    final map = {for (final row in rows) row.id: row};
    return [
      for (final id in ids)
        if (map[id] != null) map[id]!,
    ];
  }

  void scoredSort(List<TrackRow> rows, String query) {
    rows.sort((a, b) {
      double score(TrackRow r) => math.max(
        fuzzyScore(query, r.title),
        math.max(fuzzyScore(query, r.artist) * 0.9, 0),
      );
      return score(b).compareTo(score(a));
    });
  }

  Future<List<Track>> smartPlaylist(SmartRules rules, {int limit = 500}) async {
    final query = _base();
    for (final rule in rules.rules) {
      final condition = _condition(rule);
      if (condition != null) query.where((_) => condition);
    }
    final sortRule = rules.rules
        .where((r) => r.field == SmartField.playCount)
        .firstOrNull;
    if (sortRule != null) {
      query.orderBy([(t) => OrderingTerm.desc(t.playCount)]);
    } else {
      query.orderBy([(t) => OrderingTerm.desc(t.dateAdded)]);
    }
    query.limit(limit);
    final rows = await query.get();
    return rows.map(Track.fromRow).toList();
  }

  Expression<bool>? _condition(SmartRule rule) {
    final value = rule.value.trim();
    final numeric = int.tryParse(value);
    final days = int.tryParse(value);
    switch (rule.field) {
      case SmartField.playCount:
        if (numeric == null) return null;
        return rule.operator == SmartOperator.atMost
            ? _db.tracks.playCount.isSmallerOrEqualValue(numeric)
            : _db.tracks.playCount.isBiggerOrEqualValue(numeric);
      case SmartField.rating:
        if (numeric == null) return null;
        return rule.operator == SmartOperator.atMost
            ? _db.tracks.rating.isSmallerOrEqualValue(numeric)
            : _db.tracks.rating.isBiggerOrEqualValue(numeric);
      case SmartField.dateAdded:
        if (days == null) return null;
        final cutoff = DateTime.now()
            .subtract(Duration(days: days))
            .millisecondsSinceEpoch;
        return rule.operator == SmartOperator.notInLastDays
            ? _db.tracks.dateAdded.isSmallerThanValue(cutoff)
            : _db.tracks.dateAdded.isBiggerOrEqualValue(cutoff);
      case SmartField.lastPlayed:
        if (days == null) return null;
        final cutoff = DateTime.now()
            .subtract(Duration(days: days))
            .millisecondsSinceEpoch;
        return rule.operator == SmartOperator.notInLastDays
            ? _db.tracks.lastPlayedAt.isSmallerThanValue(cutoff)
            : _db.tracks.lastPlayedAt.isBiggerOrEqualValue(cutoff);
      case SmartField.artist:
        return rule.operator == SmartOperator.is_
            ? _db.tracks.artistKey.equals(keyOf(value))
            : _db.tracks.artist.contains(value);
      case SmartField.album:
        return rule.operator == SmartOperator.is_
            ? _db.tracks.album.equals(value)
            : _db.tracks.album.contains(value);
      case SmartField.genre:
        return rule.operator == SmartOperator.is_
            ? _db.tracks.genre.equals(value)
            : _db.tracks.genre.contains(value);
      case SmartField.favorite:
        final favorite = value.toLowerCase() == 'true' || value == '1';
        return _db.tracks.isFavorite.equals(favorite);
      case SmartField.title:
        return rule.operator == SmartOperator.is_
            ? _db.tracks.title.equals(value)
            : _db.tracks.title.contains(value);
    }
  }

  Future<LibraryStats> stats() async {
    final row = await _db.customSelect('''
      SELECT COUNT(*) AS tracks,
             COUNT(DISTINCT album_key) AS albums,
             COUNT(DISTINCT artist_key) AS artists,
             SUM(CASE WHEN is_favorite = 1 THEN 1 ELSE 0 END) AS favorites,
             SUM(duration_ms) AS duration,
             SUM(size_bytes) AS bytes,
             SUM(play_count) AS plays
      FROM tracks WHERE is_missing = 0
    ''').getSingle();
    final listening = await _db
        .customSelect(
          'SELECT COALESCE(SUM(ms_played), 0) AS total FROM play_history',
        )
        .getSingle();
    return LibraryStats(
      trackCount: row.read<int>('tracks'),
      albumCount: row.read<int>('albums'),
      artistCount: row.read<int>('artists'),
      favoriteCount: row.readNullable<int>('favorites') ?? 0,
      totalDuration: Duration(
        milliseconds: row.readNullable<int>('duration') ?? 0,
      ),
      totalBytes: row.readNullable<int>('bytes') ?? 0,
      playCount: row.readNullable<int>('plays') ?? 0,
      listeningTime: Duration(milliseconds: readingInt(listening, 'total')),
    );
  }

  int readingInt(QueryRow row, String column) =>
      row.readNullable<int>(column) ?? 0;

  Stream<int> watchTrackCount() {
    return _db
        .customSelect(
          'SELECT COUNT(*) AS c FROM tracks WHERE is_missing = 0',
          readsFrom: {_db.tracks},
        )
        .watchSingle()
        .map((row) => row.read<int>('c'));
  }

  Future<void> setFavorite(int id, bool favorite) async {
    await (_db.update(_db.tracks)..where((t) => t.id.equals(id))).write(
      TracksCompanion(isFavorite: Value(favorite)),
    );
  }

  Future<void> toggleFavorite(int id) async {
    final row =
        await (_db.selectOnly(_db.tracks)
              ..addColumns([_db.tracks.isFavorite])
              ..where(_db.tracks.id.equals(id)))
            .getSingle();
    final current = row.read(_db.tracks.isFavorite) ?? false;
    await setFavorite(id, !current);
  }

  Future<void> setRating(int id, int rating) async {
    await (_db.update(_db.tracks)..where((t) => t.id.equals(id))).write(
      TracksCompanion(rating: Value(rating.clamp(0, 5))),
    );
  }

  Future<List<DuplicateGroup>> duplicates() async {
    final keys = await _db.customSelect('''
      SELECT duplicate_key FROM tracks
      WHERE is_missing = 0 AND duplicate_key IS NOT NULL
      GROUP BY duplicate_key HAVING COUNT(*) > 1
    ''').get();
    final groups = <DuplicateGroup>[];
    for (final keyRow in keys) {
      final key = keyRow.read<String>('duplicate_key');
      final rows =
          await (_db.select(_db.tracks)
                ..where(
                  (t) => t.duplicateKey.equals(key) & t.isMissing.equals(false),
                )
                ..orderBy([(t) => OrderingTerm.asc(t.path)]))
              .get();
      if (rows.length > 1) {
        groups.add(DuplicateGroup(key, rows.map(Track.fromRow).toList()));
      }
    }
    return groups;
  }

  Future<List<Track>> missingTracks() async {
    final rows = await (_db.select(
      _db.tracks,
    )..where((t) => t.isMissing.equals(true))).get();
    return rows.map(Track.fromRow).toList();
  }

  Future<void> removeMissing() async {
    await (_db.delete(_db.tracks)..where((t) => t.isMissing.equals(true))).go();
  }

  Future<void> deleteTrack(int id) async {
    await (_db.delete(
      _db.playlistItems,
    )..where((t) => t.trackId.equals(id))).go();
    await (_db.delete(_db.tracks)..where((t) => t.id.equals(id))).go();
  }

  Stream<List<Track>> watchTracksByIds(List<int> ids) {
    if (ids.isEmpty) return Stream.value(const []);
    final query = _db.select(_db.tracks)..where((t) => t.id.isIn(ids));
    return query.watch().map((rows) => rows.map(Track.fromRow).toList());
  }

  Future<String?> albumArtworkFor(String albumKey) async {
    final row = await _db
        .customSelect(
          'SELECT artwork_key FROM tracks WHERE album_key = ? AND artwork_key IS NOT NULL LIMIT 1',
          variables: [Variable<String>(albumKey)],
        )
        .getSingleOrNull();
    return row?.readNullable<String>('artwork_key');
  }
}
