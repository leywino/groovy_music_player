import 'package:drift/drift.dart' show Value;
import 'package:groovy_music_player/core/db/groovy_database.dart';
import 'package:groovy_music_player/domain/models.dart';

import '../../helpers/app_harness.dart';
import 'golden_harness.dart';

/// Populates a realistic library: five albums, five artists, favourite tracks
/// and listening history. Returns the loaded tracks in a stable order.
Future<List<Track>> seedRichLibrary(TestHarness harness) async {
  final art = seedArtwork(harness);
  final tracks = <int>[];

  Future<void> add(
    String title,
    String artist,
    String album,
    String genre,
    String artwork,
    int number, {
    bool favorite = false,
    int playCount = 0,
    int rating = 0,
    int? lastPlayedAt,
    int durationMs = 214000,
    String? lyrics,
  }) async {
    final id = await harness.seedTrack(
      title: title,
      artist: artist,
      album: album,
      genre: genre,
      artworkKey: artwork,
      trackNumber: number,
      favorite: favorite,
      playCount: playCount,
      rating: rating,
      lastPlayedAt: lastPlayedAt,
      durationMs: durationMs,
      lyrics: lyrics,
    );
    tracks.add(id);
  }

  final played = DateTime(2024, 1, 20, 21, 12).millisecondsSinceEpoch;
  final earlier = DateTime(2024, 1, 18, 8, 40).millisecondsSinceEpoch;

  await add(
    'Midnight City',
    'M83',
    'Hurry Up, We Are Dreaming',
    'Electronic',
    art.neon,
    1,
    favorite: true,
    playCount: 42,
    rating: 5,
    lastPlayedAt: played,
    lyrics: '''[00:00.00]Waiting in the city glow
[00:12.00]Neon rivers overflow
[00:24.00]Every window burning slow
[00:36.00]We are dreaming, don't you know
[00:48.00]Midnight city calls my name
[01:00.00]Nothing here will stay the same
[01:12.00]Chasing light through every frame
[01:24.00]We are dreaming all the same''',
  );
  await add(
    'Wait',
    'M83',
    'Hurry Up, We Are Dreaming',
    'Electronic',
    art.neon,
    2,
    playCount: 18,
    rating: 4,
    lastPlayedAt: earlier,
  );
  await add(
    'Outro',
    'M83',
    'Hurry Up, We Are Dreaming',
    'Electronic',
    art.neon,
    3,
    playCount: 9,
    rating: 4,
  );
  await add(
    'Aurora',
    'Nova',
    'Night Signals',
    'Ambient',
    art.sunset,
    1,
    favorite: true,
    playCount: 31,
    rating: 5,
    lastPlayedAt: played,
  );
  await add(
    'Comet',
    'Nova',
    'Night Signals',
    'Ambient',
    art.sunset,
    2,
    playCount: 12,
    rating: 3,
    lastPlayedAt: earlier,
  );
  await add(
    'Glass Horizon',
    'Nova',
    'Night Signals',
    'Ambient',
    art.sunset,
    3,
    playCount: 5,
  );
  await add(
    'Paper Boats',
    'Lumen',
    'Slow Light',
    'Indie',
    art.forest,
    1,
    favorite: true,
    playCount: 27,
    rating: 5,
    lastPlayedAt: earlier,
  );
  await add(
    'Fever Dream',
    'Lumen',
    'Slow Light',
    'Indie',
    art.forest,
    2,
    playCount: 7,
    rating: 4,
  );
  await add(
    'Tidal',
    'Lumen',
    'Slow Light',
    'Indie',
    art.forest,
    3,
    playCount: 3,
  );
  await add(
    'Static Bloom',
    'Harbor',
    'Low Tide',
    'Rock',
    art.neon,
    1,
    playCount: 15,
    rating: 4,
    lastPlayedAt: earlier,
  );
  await add(
    'Undertow',
    'Harbor',
    'Low Tide',
    'Rock',
    art.neon,
    2,
    playCount: 4,
  );
  await add(
    'Northbound',
    'Harbor',
    'Low Tide',
    'Rock',
    art.neon,
    3,
    playCount: 2,
  );
  await add(
    'Ivory Rooms',
    'Sable',
    'Interiors',
    'Jazz',
    art.sunset,
    1,
    favorite: true,
    playCount: 22,
    rating: 5,
    lastPlayedAt: played,
    durationMs: 286000,
  );
  await add(
    'Velvet Hour',
    'Sable',
    'Interiors',
    'Jazz',
    art.sunset,
    2,
    playCount: 11,
    rating: 3,
  );
  await add(
    'Last Call',
    'Sable',
    'Interiors',
    'Jazz',
    art.sunset,
    3,
    playCount: 6,
    durationMs: 241000,
  );

  final playlist = await harness.services.playlists.create(
    name: 'Late night drive',
    description: 'Neon roads and quiet synths',
  );
  await harness.services.playlists.addTracks(playlist, [
    tracks[0],
    tracks[3],
    tracks[9],
    tracks[12],
  ]);
  final smart = await harness.services.playlists.create(
    name: 'Heavy rotation',
    smart: true,
    rules: const SmartRules([
      SmartRule(SmartField.playCount, SmartOperator.atLeast, '10'),
    ]),
  );
  await harness.services.playlists.addTracks(smart, const []);

  for (var i = 0; i < 8; i++) {
    final id = tracks[i % 4 == 0 ? 0 : i];
    final historyId = await harness.services.history.recordStart(id, 'golden');
    await harness.services.history.updateProgress(historyId, 180000);
    await harness.services.history.finish(
      historyId,
      msPlayed: 180000,
      completed: true,
      skipped: false,
      trackId: id,
    );
    // Fixed monthly timestamps keep charts deterministic and populated.
    final startedAt = DateTime(2024, i + 1, 12, 20).millisecondsSinceEpoch;
    await (harness.db.update(harness.db.playHistory)
          ..where((row) => row.id.equals(historyId)))
        .write(PlayHistoryCompanion(startedAt: Value(startedAt)));
  }

  return harness.services.library.byIds(tracks);
}
