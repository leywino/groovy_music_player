import 'dart:io';

import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:groovy_music_player/core/db/groovy_database.dart';

import 'generated_migrations/schema.dart';

void main() {
  test('schema v1 matches the generated snapshot', () async {
    final verifier = SchemaVerifier(GeneratedHelper());
    final connection = await verifier.startAt(1);
    final db = GroovyDatabase(connection);
    await verifier.migrateAndValidate(db, 1);
    await db.close();
  });

  test('fresh database creates all tables and query indexes', () async {
    final db = GroovyDatabase.memory();
    addTearDown(db.close);

    final tables = await db
        .customSelect("SELECT name FROM sqlite_master WHERE type = 'table'")
        .get();
    expect(
      tables.map((row) => row.read<String>('name')),
      containsAll([
        'tracks',
        'playlists',
        'playlist_items',
        'play_history',
        'app_meta',
      ]),
    );

    final indexes = await db
        .customSelect("SELECT name FROM sqlite_master WHERE type = 'index'")
        .get();
    final names = indexes.map((row) => row.read<String>('name')).toSet();
    expect(
      names,
      containsAll([
        'idx_tracks_album',
        'idx_tracks_artist',
        'idx_tracks_genre',
        'idx_tracks_folder',
        'idx_tracks_added',
        'idx_tracks_played',
        'idx_history_time',
        'idx_history_track',
        'idx_playlist_items',
      ]),
    );

    final version = await db.customSelect('PRAGMA user_version').getSingle();
    expect(version.data.values.single, 1);
  });

  test('reopening a v1 file preserves user data', () async {
    final dir = await Directory.systemTemp.createTemp('groovy_db_');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/groovy.db');

    var db = GroovyDatabase(NativeDatabase(file));
    final trackId = await db
        .into(db.tracks)
        .insert(
          TracksCompanion.insert(
            path: '/music/aurora.flac',
            title: 'Aurora',
            album: const Value('Night'),
            artist: const Value('Nova'),
            albumArtist: const Value('Nova'),
            isFavorite: const Value(true),
            rating: const Value(4),
          ),
        );
    final playlistId = await db
        .into(db.playlists)
        .insert(
          PlaylistsCompanion.insert(
            name: 'Late night',
            createdAt: DateTime.now().millisecondsSinceEpoch,
            updatedAt: DateTime.now().millisecondsSinceEpoch,
          ),
        );
    await db
        .into(db.playlistItems)
        .insert(
          PlaylistItemsCompanion.insert(
            playlistId: playlistId,
            trackId: trackId,
            position: 0,
            addedAt: DateTime.now().millisecondsSinceEpoch,
          ),
        );
    await db.close();

    db = GroovyDatabase(NativeDatabase(file));
    addTearDown(db.close);
    final track = await db.select(db.tracks).getSingle();
    expect(track.title, 'Aurora');
    expect(track.isFavorite, isTrue);
    expect(track.rating, 4);
    expect(await db.select(db.playlists).get(), hasLength(1));
    expect(await db.select(db.playlistItems).get(), hasLength(1));
  });

  test('duplicate paths and duplicate playlist entries are rejected', () async {
    final db = GroovyDatabase.memory();
    addTearDown(db.close);

    Future<int> addTrack() => db
        .into(db.tracks)
        .insert(TracksCompanion.insert(path: '/music/a.flac', title: 'A'));

    final trackId = await addTrack();
    await expectLater(addTrack(), throwsA(isA<SqliteException>()));

    final playlistId = await db
        .into(db.playlists)
        .insert(
          PlaylistsCompanion.insert(name: 'Mix', createdAt: 1, updatedAt: 1),
        );
    final item = PlaylistItemsCompanion.insert(
      playlistId: playlistId,
      trackId: trackId,
      position: 0,
      addedAt: 1,
    );
    await db.into(db.playlistItems).insert(item);
    await expectLater(
      db.into(db.playlistItems).insert(item),
      throwsA(isA<SqliteException>()),
    );
  });

  test('deleting a track cascades to playlist items and history', () async {
    final db = GroovyDatabase.memory();
    addTearDown(db.close);
    final trackId = await db
        .into(db.tracks)
        .insert(TracksCompanion.insert(path: '/music/a.flac', title: 'A'));
    final playlistId = await db
        .into(db.playlists)
        .insert(
          PlaylistsCompanion.insert(name: 'Mix', createdAt: 1, updatedAt: 1),
        );
    await db
        .into(db.playlistItems)
        .insert(
          PlaylistItemsCompanion.insert(
            playlistId: playlistId,
            trackId: trackId,
            position: 0,
            addedAt: 1,
          ),
        );
    await db
        .into(db.playHistory)
        .insert(PlayHistoryCompanion.insert(trackId: trackId, startedAt: 1));

    await (db.delete(db.tracks)..where((t) => t.id.equals(trackId))).go();

    expect(await db.select(db.playlistItems).get(), isEmpty);
    expect(await db.select(db.playHistory).get(), isEmpty);
  });

  test('a failing transaction leaves no partial writes', () async {
    final db = GroovyDatabase.memory();
    addTearDown(db.close);

    await expectLater(
      db.transaction(() async {
        await db
            .into(db.tracks)
            .insert(TracksCompanion.insert(path: '/music/a.flac', title: 'A'));
        await db
            .into(db.tracks)
            .insert(TracksCompanion.insert(path: '/music/b.flac', title: 'B'));
        throw StateError('interrupted restore');
      }),
      throwsA(isA<StateError>()),
    );

    expect(await db.select(db.tracks).get(), isEmpty);
  });

  test('stored records with missing optional columns still read', () async {
    final db = GroovyDatabase.memory();
    addTearDown(db.close);

    // A row written by an older/partial writer that relies on defaults.
    await db.customStatement(
      "INSERT INTO tracks (path, title) VALUES ('/music/loose.mp3', 'Loose')",
    );
    final track = await db.select(db.tracks).getSingle();
    expect(track.album, '');
    expect(track.artist, '');
    expect(track.isMissing, isFalse);
    expect(track.artworkKey, isNull);
    expect(track.durationMs, 0);
  });
}
