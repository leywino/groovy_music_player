import 'package:flutter_test/flutter_test.dart';
import 'package:groovy_music_player/core/theme/app_theme.dart';
import 'package:groovy_music_player/core/widgets/common.dart';
import 'package:groovy_music_player/features/player/mini_player.dart';
import 'package:groovy_music_player/features/player/now_playing_screen.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/app_harness.dart';
import 'helpers/fixtures.dart';
import 'helpers/golden_harness.dart';

void main() {
  setUpAll(loadGoldenFonts);

  Future<TestHarness> rich(WidgetTester tester) async {
    final harness = await TestHarness.create();
    addTearDown(harness.dispose);
    final tracks = await seedRichLibrary(harness);
    final playback = harness.services.playback;
    await playback.setQueue(tracks, startIndex: 0);
    return harness;
  }

  testWidgets('track tile states', (tester) async {
    await setViewport(tester, size: phoneStandard, pixelRatio: 1);
    final harness = await rich(tester);
    final tracks = await harness.services.library.allTracks();
    final long = tracks.first;
    await tester.pumpWidget(
      goldenApp(
        harness,
        Scaffold(
          body: ListView(
            children: [
              TrackTile(
                track: long,
                subtitle: 'Nova · Night Signals',
                onTap: () {},
                onMore: () {},
              ),
              TrackTile(
                track: tracks[1],
                subtitle: 'Favourite track',
                onTap: () {},
                onMore: () {},
              ),
              TrackTile(
                track: tracks[2],
                subtitle: 'A deliberately long artist and album name that must not overflow',
                onTap: () {},
                onMore: () {},
              ),
              TrackTile(
                track: tracks[3],
                showArtwork: false,
                showIndex: true,
                index: 3,
                subtitle: 'Index layout',
                onTap: () {},
                onMore: () {},
              ),
            ],
          ),
        ),
      ),
    );
    await settleGolden(tester);
    await expectGolden(tester, 'component_track_tiles');
    await closeGolden(tester);
  });

  testWidgets('empty and error states', (tester) async {
    await setViewport(tester, size: phoneStandard, pixelRatio: 1);
    final harness = await rich(tester);
    await tester.pumpWidget(
      goldenApp(
        harness,
        Scaffold(
          body: Column(
            children: [
              const Expanded(
                child: EmptyState(
                  icon: Icons.library_music_outlined,
                  title: 'No songs yet',
                  message: 'Add music to your device, then scan to build your library.',
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: ErrorState(
                  message: 'The scan could not finish. Your existing library is safe.',
                  onRetry: () {},
                ),
              ),
              const SectionSkeleton(height: 76),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
    await settleGolden(tester);
    await expectGolden(tester, 'component_empty_states');
    await closeGolden(tester);
  });

  testWidgets('mini player', (tester) async {
    await setViewport(tester, size: phoneStandard, pixelRatio: 1);
    final harness = await rich(tester);
    await tester.pumpWidget(
      goldenApp(
        harness,
        Scaffold(
          body: Align(
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: const MiniPlayer(),
            ),
          ),
        ),
      ),
    );
    await settleGolden(tester);
    await expectGolden(tester, 'component_mini_player');
    await closeGolden(tester);
  });

  testWidgets('now playing without artwork', (tester) async {
    await setViewport(tester, size: phoneStandard, pixelRatio: 1);
    final harness = await TestHarness.create();
    addTearDown(harness.dispose);
    final id = await harness.seedTrack(
      title: 'Untitled Demo',
      artist: 'Unknown Artist',
      album: 'Demos',
    );
    final track = (await harness.services.library.byIds([id])).single;
    await harness.services.playback.playTrack(track);
    await tester.pumpWidget(
      goldenApp(
        harness,
        const NowPlayingScreen(),
        theme: AppTheme.build(dark: true, accent: accents.first.color),
      ),
    );
    await settleGolden(tester);
    await expectGolden(tester, 'now_playing_no_artwork');
    await closeGolden(tester);
  });

  testWidgets('now playing compact height', (tester) async {
    await setViewport(tester, size: const Size(360, 640), pixelRatio: 1);
    final harness = await rich(tester);
    await tester.pumpWidget(goldenApp(harness, const NowPlayingScreen()));
    await settleGolden(tester);
    await expectGolden(tester, 'now_playing_compact');
    await closeGolden(tester);
  });

  testWidgets('queue sheet compact height', (tester) async {
    await setViewport(tester, size: const Size(360, 640), pixelRatio: 1);
    final harness = await rich(tester);
    await tester.pumpWidget(goldenApp(harness, const NowPlayingScreen()));
    await settleGolden(tester);
    await tester.tap(find.byIcon(Icons.queue_music_rounded));
    await settleGolden(tester);
    await expectGolden(tester, 'queue_compact');
    await closeGolden(tester);
  });
}
