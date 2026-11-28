import 'package:drift/drift.dart' hide isNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:groovy_music_player/core/db/groovy_database.dart';
import 'package:groovy_music_player/data/history_repository.dart';
import 'package:groovy_music_player/data/library_repository.dart';
import 'package:groovy_music_player/data/playlist_repository.dart';
import 'package:groovy_music_player/data/queue_session_repository.dart';
import 'package:groovy_music_player/domain/models.dart';

Future<int> insertTrack(
  GroovyDatabase db, {
  required String title,
  String artist = 'Artist',
  String album = 'Album',
  String genre = 'Rock',
  int playCount = 0,
  bool favorite = false,
  bool missing = false,
  int durationMs = 180000,
}) {
  final token = '$title ${artist.toLowerCase()}';
  return db
      .into(db.tracks)
      .insert(
        TracksCompanion.insert(
          path: 'file:///music/${title.replaceAll(' ', '_')}.mp3',
          title: title,
          artist: Value(artist),
          album: Value(album),
          albumKey: Value('${artist.toLowerCase()}|${album.toLowerCase()}'),
          albumArtist: Value(artist),
          artistKey: Value(artist.toLowerCase()),
          genre: Value(genre),
          folderPath: Value('/music/$artist'),
          durationMs: Value(durationMs),
          dateAdded: Value(DateTime(2024, 1, 1).millisecondsSinceEpoch),
          searchText: Value(token.toLowerCase()),
          playCount: Value(playCount),
          isFavorite: Value(favorite),
          isMissing: Value(missing),
        ),
      );
}

void main() {
  late GroovyDatabase db;
  late LibraryRepository library;
  late PlaylistRepository playlists;
  late HistoryRepository history;
  late QueueSessionRepository queueSessions;

  setUp(() {
    db = GroovyDatabase.memory();
    library = LibraryRepository(db);
    playlists = PlaylistRepository(db);
    history = HistoryRepository(db);
    queueSessions = QueueSessionRepository(db);
  });

  tearDown(() => db.close());

  group('library queries', () {
    test('filters missing tracks and aggregates albums and artists', () async {
      await insertTrack(db, title: 'Alpha', artist: 'Nova', album: 'First');
      await insertTrack(
        db,
        title: 'Beta',
        artist: 'Nova',
        album: 'First',
        durationMs: 60000,
      );
      await insertTrack(db, title: 'Hidden', missing: true);

      final tracks = await library.watchTracks().first;
      expect(tracks.map((t) => t.title), containsAll(['Alpha', 'Beta']));
      expect(tracks.any((t) => t.isMissing), isFalse);

      final albums = await library.watchAlbums().first;
      expect(albums.single.title, 'First');
      expect(albums.single.trackCount, 2);
      expect(albums.single.duration, const Duration(minutes: 4));

      final artists = await library.watchArtists().first;
      expect(artists.single.name, 'Nova');
      expect(artists.single.trackCount, 2);

      final stats = await library.stats();
      expect(stats.trackCount, 2);
      expect(stats.albumCount, 1);
      expect(stats.artistCount, 1);
    });

    test('sorting, favorites and recently played are live streams', () async {
      final b = await insertTrack(db, title: 'Bravo', favorite: true);
      await insertTrack(db, title: 'Alpha');
      await db.customUpdate(
        'UPDATE tracks SET last_played_at = ? WHERE id = ?',
        variables: [
          Variable(DateTime.now().millisecondsSinceEpoch),
          Variable(b),
        ],
      );

      final sorted = await library.watchTracks().first;
      expect(sorted.first.title, 'Alpha');

      final favorites = await library.watchFavoriteTracks().first;
      expect(favorites.single.title, 'Bravo');

      final recent = await library.watchRecentlyPlayed().first;
      expect(recent.single.title, 'Bravo');
    });
  });

  group('search', () {
    test('finds by title, artist, album and tolerates typos', () async {
      await insertTrack(db, title: 'Midnight City', artist: 'M83');
      await insertTrack(db, title: 'Other', artist: 'Different');

      expect((await library.search('midnight')).single.title, 'Midnight City');
      expect((await library.search('m83')).single.title, 'Midnight City');
      expect(
        (await library.search('midnite')).map((t) => t.title),
        contains('Midnight City'),
      );
      expect(await library.search('   '), isEmpty);
    });

    test('returns nothing for unrelated queries', () async {
      await insertTrack(db, title: 'Midnight City');
      expect(await library.search('zzzzzz'), isEmpty);
    });

    test('keeps strict matches when fuzzy fallback adds results', () async {
      await insertTrack(db, title: 'Aurora', artist: 'Nova');
      await insertTrack(db, title: 'Aurors', artist: 'Other');

      final results = await library.search('aurora');
      expect(results.map((t) => t.title), contains('Aurora'));
      expect(results.first.title, 'Aurora');
    });
  });

  group('smart playlists', () {
    test('applies field and operator rules', () async {
      await insertTrack(db, title: 'Popular', playCount: 12, favorite: true);
      await insertTrack(db, title: 'Rare', playCount: 1);

      final results = await library.smartPlaylist(
        const SmartRules([
          SmartRule(SmartField.playCount, SmartOperator.atLeast, '10'),
        ]),
      );
      expect(results.map((t) => t.title), ['Popular']);

      final artists = await library.smartPlaylist(
        const SmartRules([
          SmartRule(SmartField.artist, SmartOperator.contains, 'artist'),
        ]),
      );
      expect(artists, hasLength(2));
    });

    test('empty rules returns the library ordered by date added', () async {
      await insertTrack(db, title: 'One');
      await insertTrack(db, title: 'Two');
      expect(await library.smartPlaylist(SmartRules.empty), hasLength(2));
    });
  });

  group('playlists', () {
    test('add, reorder and remove keep stable ordering', () async {
      final a = await insertTrack(db, title: 'A');
      final b = await insertTrack(db, title: 'B');
      final c = await insertTrack(db, title: 'C');
      final id = await playlists.create(name: 'Road trip');

      await playlists.addTracks(id, [a, b, c]);
      expect((await playlists.tracks(id)).map((t) => t.title), ['A', 'B', 'C']);
      expect((await playlists.byId(id))?.trackCount, 3);

      await playlists.reorderByTrackIds(id, [c, a, b]);
      expect((await playlists.tracks(id)).map((t) => t.title), ['C', 'A', 'B']);

      await playlists.removeTrack(id, a);
      expect((await playlists.tracks(id)).map((t) => t.title), ['C', 'B']);
    });

    test('duplicate additions are ignored and deletion cascades', () async {
      final a = await insertTrack(db, title: 'A');
      final id = await playlists.create(name: 'Duplicates');
      await playlists.addTracks(id, [a, a]);
      expect(await playlists.tracks(id), hasLength(1));

      await playlists.delete(id);
      expect(await playlists.byId(id), isNull);
    });

    test('reports and removes unavailable entries', () async {
      final a = await insertTrack(db, title: 'A');
      final b = await insertTrack(db, title: 'B', missing: true);
      final id = await playlists.create(name: 'Mixed');
      await playlists.addTracks(id, [a, b]);

      expect(await playlists.watchMissingCount(id).first, 1);
      expect((await playlists.tracks(id)).map((t) => t.title), ['A']);

      expect(await playlists.removeMissing(id), 1);
      expect(await playlists.watchMissingCount(id).first, 0);
      expect((await playlists.byId(id))?.trackCount, 1);
    });

    test('smart playlist persists rules', () async {
      final id = await playlists.create(
        name: 'Favorites',
        smart: true,
        rules: const SmartRules([
          SmartRule(SmartField.favorite, SmartOperator.is_, 'true'),
        ]),
      );
      final playlist = await playlists.byId(id);
      expect(playlist?.isSmart, isTrue);
      expect(playlist?.rules?.rules.single.field, SmartField.favorite);
    });
  });

  group('history', () {
    test('records plays, progress and listening statistics', () async {
      final a = await insertTrack(db, title: 'A', artist: 'Nova');
      final b = await insertTrack(db, title: 'B', artist: 'Nova');

      final first = await history.recordStart(a, 'session');
      await history.updateProgress(first, 120000);
      await history.finish(
        first,
        msPlayed: 120000,
        completed: true,
        skipped: false,
      );
      final second = await history.recordStart(b, 'session');
      await history.finish(
        second,
        msPlayed: 5000,
        completed: false,
        skipped: true,
        trackId: b,
      );

      final summary = await history.watchSummary().first;
      expect(summary.plays, 2);
      expect(summary.uniqueTracks, 2);
      expect(summary.totalTime, const Duration(milliseconds: 125000));

      final tops = await history.topTracks();
      expect(tops, isNotEmpty);

      final track = (await library.watchTracks().first).firstWhere(
        (t) => t.id == b,
      );
      expect(track.playCount, 1);
    });

    test('monthly listening aggregates and anchors at latest play', () async {
      final a = await insertTrack(db, title: 'A');
      final first = await history.recordStart(a, 'session');
      await history.finish(
        first,
        msPlayed: 60000,
        completed: true,
        skipped: false,
        trackId: a,
      );
      final second = await history.recordStart(a, 'session');
      await history.finish(
        second,
        msPlayed: 120000,
        completed: true,
        skipped: false,
        trackId: a,
      );
      await (db.update(db.playHistory)..where((r) => r.id.equals(first))).write(
        PlayHistoryCompanion(
          startedAt: Value(DateTime(2024, 1, 15).millisecondsSinceEpoch),
        ),
      );
      await (db.update(
        db.playHistory,
      )..where((r) => r.id.equals(second))).write(
        PlayHistoryCompanion(
          startedAt: Value(DateTime(2024, 3, 2).millisecondsSinceEpoch),
        ),
      );

      final points = await history.monthlyListening(months: 4);
      expect(points, hasLength(4));
      expect(points.first.day, DateTime(2023, 12));
      expect(points[1].duration, const Duration(minutes: 1));
      expect(points[3].duration, const Duration(minutes: 2));
    });

    test('clearAll removes history but keeps library data', () async {
      final a = await insertTrack(db, title: 'A');
      await history.recordStart(a, 'session');
      await history.clearAll();

      final summary = await history.watchSummary().first;
      expect(summary.plays, 0);
      expect(await library.watchTracks().first, hasLength(1));
    });
  });

  group('saved queues', () {
    test('saves, resolves in order, remaps a missing current track', () async {
      final a = await library.byIds([await insertTrack(db, title: 'Alpha')]);
      final b = await library.byIds([await insertTrack(db, title: 'Bravo')]);
      await queueSessions.save(
        name: 'Night drive',
        tracks: [...a, ...b],
        index: 1,
        positionMs: 45000,
      );

      final sessions = await queueSessions.list();
      expect(sessions, hasLength(1));
      expect(sessions.single.name, 'Night drive');
      expect(sessions.single.paths, [a.single.path, b.single.path]);

      var resolved = await queueSessions.resolve(sessions.single);
      expect(resolved.tracks.map((t) => t.title), ['Alpha', 'Bravo']);
      expect(resolved.index, 1);
      expect(resolved.positionMs, 45000);

      await (db.update(db.tracks)..where((t) => t.id.equals(b.single.id)))
          .write(const TracksCompanion(isMissing: Value(true)));
      resolved = await queueSessions.resolve(sessions.single);
      expect(resolved.tracks.map((t) => t.title), ['Alpha']);
      expect(resolved.index, 0);
      expect(resolved.positionMs, 0);

      await queueSessions.delete(sessions.single.id);
      expect(await queueSessions.list(), isEmpty);
    });

    test('keeps a restored position for the same current track', () async {
      final tracks = await library.byIds([
        await insertTrack(db, title: 'Alpha'),
        await insertTrack(db, title: 'Bravo'),
      ]);
      await queueSessions.save(
        name: 'Saved',
        tracks: tracks,
        index: 0,
        positionMs: 12000,
      );
      final resolved = await queueSessions.resolve(
        (await queueSessions.list()).single,
      );
      expect(resolved.index, 0);
      expect(resolved.positionMs, 12000);
    });
  });
}
