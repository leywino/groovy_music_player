import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:groovy_music_player/core/artwork/artwork_store.dart';
import 'package:groovy_music_player/core/db/groovy_database.dart';
import 'package:groovy_music_player/data/library_repository.dart';
import 'package:groovy_music_player/data/media_source.dart';
import 'package:groovy_music_player/data/scan_service.dart';

import 'dart:io';

ScannedTrack scanned(
  String name, {
  String artist = 'Nova',
  String album = 'First',
  int modified = 1000,
  int size = 512,
  double? replayGain,
  String folder = '/music',
  Uint8List? artworkBytes,
}) => ScannedTrack(
  uri: 'file:///music/$name.mp3',
  filePath: '/music/$name.mp3',
  title: name,
  artist: artist,
  album: album,
  albumArtist: artist,
  genre: 'Rock',
  durationMs: 60000,
  trackNumber: 1,
  discNumber: 1,
  year: 2024,
  dateAddedMs: 1000,
  dateModifiedMs: modified,
  sizeBytes: size,
  folderPath: folder,
  format: 'mp3',
  replayGainTrack: replayGain,
  artworkBytes: artworkBytes,
);

class FakeSource implements MediaSource {
  FakeSource(this.tracks);
  List<ScannedTrack> tracks;
  bool returnAll = true;
  Uint8List? Function(ScannedTrack track)? artwork;

  @override
  bool get supportsIncremental => true;

  @override
  Future<Uint8List?> artworkFor(ScannedTrack track) async =>
      artwork?.call(track);

  @override
  Future<List<ScannedTrack>> scan({
    required int sinceMs,
    void Function(int)? onProgress,
  }) async {
    onProgress?.call(tracks.length);
    if (returnAll || sinceMs == 0) return tracks;
    return tracks;
  }
}

void main() {
  late Directory temp;
  late GroovyDatabase db;
  late LibraryRepository library;
  late FakeSource source;
  late ScanService scan;

  setUp(() async {
    temp = await Directory.systemTemp.createTemp('groovy_test_');
    db = GroovyDatabase.memory();
    library = LibraryRepository(db);
    source = FakeSource([scanned('Alpha'), scanned('Beta')]);
    scan = ScanService(db, source, ArtworkStore.forTesting(temp));
  });

  tearDown(() async {
    await db.close();
    await temp.delete(recursive: true);
  });

  test('first scan indexes the full library', () async {
    final report = await scan.scan(full: true);

    expect(report.added, 2);
    expect(report.updated, 0);
    expect(report.cancelled, isFalse);
    expect(await library.watchTracks().first, hasLength(2));
  });

  test('second scan is incremental and updates changed files', () async {
    await scan.scan(full: true);

    source.tracks = [
      scanned('Alpha'),
      scanned('Beta', modified: 2000),
      scanned('Gamma'),
    ];
    final report = await scan.scan(full: false);

    expect(report.added, 1);
    expect(report.updated, 1);
    expect(await library.watchTracks().first, hasLength(3));
  });

  test('full scan marks missing files instead of deleting them', () async {
    await scan.scan(full: true);
    source.tracks = [scanned('Alpha')];

    final report = await scan.scan(full: true);

    expect(report.removed, 1);
    final visible = await library.watchTracks().first;
    expect(visible.map((t) => t.title), ['Alpha']);
    final missing = await library.missingTracks();
    expect(missing.single.title, 'Beta');

    // A file that comes back is restored by the next scan.
    source.tracks = [scanned('Alpha'), scanned('Beta')];
    await scan.scan(full: true);
    expect(await library.watchTracks().first, hasLength(2));
    expect(await library.missingTracks(), isEmpty);
  });

  test('incremental scan never marks unseen tracks missing', () async {
    await scan.scan(full: true);
    source.tracks = [scanned('Alpha', modified: 3000)];

    await scan.scan(full: false);

    expect(await library.watchTracks().first, hasLength(2));
    expect(await library.missingTracks(), isEmpty);
  });

  test('metadata changes update tags and preserve user flags', () async {
    await scan.scan(full: true);
    final before = (await library.watchTracks().first).firstWhere(
      (t) => t.title == 'Alpha',
    );
    await library.setFavorite(before.id, true);

    source.tracks = [
      scanned('Alpha', modified: 5000, size: 999),
      scanned('Beta'),
    ];
    await scan.scan(full: false);

    final after = (await library.watchTracks().first).firstWhere(
      (t) => t.title == 'Alpha',
    );
    expect(after.isFavorite, isTrue);
    expect(after.sizeBytes, 999);
  });

  test('metadata changes refresh replay gain', () async {
    await scan.scan(full: true);
    source.tracks = [
      scanned('Alpha', modified: 5000, replayGain: -7.5),
      scanned('Beta'),
    ];
    await scan.scan(full: false);

    final after = (await library.watchTracks().first).firstWhere(
      (t) => t.title == 'Alpha',
    );
    expect(after.replayGainTrack, -7.5);
  });

  test(
    'cancelled metadata pass does not advance the incremental watermark',
    () async {
      await scan.scan(full: true);
      final before = await (db.select(
        db.appMeta,
      )..where((t) => t.key.equals('last_scan_at'))).getSingle();
      source.tracks = [scanned('Alpha', modified: 9000), scanned('Beta')];

      final report = await scan.scan(
        full: false,
        onProgress: (progress) {
          if (progress.phase == ScanPhase.metadata) scan.cancel();
        },
      );

      expect(report.cancelled, isTrue);
      final after = await (db.select(
        db.appMeta,
      )..where((t) => t.key.equals('last_scan_at'))).getSingle();
      expect(after.value, before.value);
    },
  );

  test('excluded folders and their children are not indexed', () async {
    var excluded = ['/music/private'];
    final filtered = ScanService(
      db,
      source,
      ArtworkStore.forTesting(temp),
      excludedFolders: () => excluded,
    );
    source.tracks = [
      scanned('Kept'),
      scanned('Hidden', folder: '/music/private'),
      scanned('Nested', folder: '/music/private/deep'),
    ];

    await filtered.scan(full: true);
    expect((await library.watchTracks().first).map((t) => t.title), ['Kept']);

    excluded = [];
    await filtered.scan(full: true);
    expect(await library.watchTracks().first, hasLength(3));
  });

  test('album artwork falls back across tracks without embedded art', () async {
    final art = Uint8List.fromList([1, 2, 3, 4]);
    source.tracks = [
      scanned('Paper Planes', album: 'Coastal'),
      scanned('Low Tide', album: 'Coastal', artworkBytes: art),
    ];

    final report = await scan.scan(full: true);

    expect(report.artworkFound, 1);
    expect(await library.albumArtworkFor('nova|coastal'), isNotNull);
  });

  test('full rescan assigns new artwork to unchanged rows', () async {
    await scan.scan(full: true);
    expect(await library.albumArtworkFor('nova|first'), isNull);

    final art = Uint8List.fromList([9, 8, 7]);
    source.artwork = (_) => art;
    final report = await scan.scan(full: true);

    expect(report.updated, 0);
    final key = await library.albumArtworkFor('nova|first');
    expect(key, isNotNull);
    expect(
      (await library.watchTracks().first).map((track) => track.artworkKey),
      everyElement(key),
    );
  });

  test('cancellation stops a scan and reports it', () async {
    source.tracks = [for (var i = 0; i < 40; i++) scanned('Track $i')];
    final report = await scan.scan(
      full: true,
      onProgress: (progress) {
        if (progress.phase == ScanPhase.discovering) scan.cancel();
      },
    );
    expect(report.cancelled, isTrue);
    expect(report.added, 0);
  });
}
