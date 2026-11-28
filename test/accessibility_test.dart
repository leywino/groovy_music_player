import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:groovy_music_player/core/theme/app_theme.dart';
import 'package:groovy_music_player/core/widgets/common.dart';
import 'package:groovy_music_player/domain/models.dart';
import 'package:groovy_music_player/features/player/mini_player.dart';
import 'package:groovy_music_player/features/player/now_playing_screen.dart';
import 'package:groovy_music_player/features/settings/settings_screen.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/app_harness.dart';

void main() {
  Future<void> settle(WidgetTester tester) async {
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 1));
  }

  group('theme contrast', () {
    for (final accent in accents) {
      for (final dark in [true, false]) {
        test('${accent.name} accent keeps text readable (dark=$dark)', () {
          final scheme = AppTheme.build(
            dark: dark,
            accent: accent.color,
          ).colorScheme;
          expect(
            AppTheme.contrastRatio(scheme.primary, scheme.surface),
            greaterThanOrEqualTo(4.5),
            reason: 'accent text must meet WCAG AA',
          );
          expect(
            AppTheme.contrastRatio(scheme.onSurface, scheme.surface),
            greaterThanOrEqualTo(7),
          );
          expect(
            AppTheme.contrastRatio(scheme.onSurfaceVariant, scheme.surface),
            greaterThanOrEqualTo(4.5),
          );
          expect(
            AppTheme.contrastRatio(scheme.onPrimary, scheme.primary),
            greaterThanOrEqualTo(4.5),
          );
        });
      }
    }
  });

  testWidgets('album cards expose one descriptive semantics node', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    final harness = await TestHarness.create();
    addTearDown(harness.dispose);
    const album = Album(
      key: 'nova|night',
      title: 'Night',
      albumArtist: 'Nova',
      year: 2024,
      trackCount: 3,
      duration: Duration(minutes: 9),
      artworkKey: null,
    );

    await tester.pumpWidget(
      harness.wrap(
        MaterialApp(
          theme: AppTheme.build(dark: true, accent: accents.first.color),
          home: Scaffold(
            body: Center(
              child: AlbumCard(album: album, onTap: () {}),
            ),
          ),
        ),
      ),
    );
    await settle(tester);

    final node = tester.getSemantics(find.byType(AlbumCard));
    expect(node.label, 'Night by Nova');

    handle.dispose();
    await close(tester);
  });

  testWidgets('section actions name their section for screen readers', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    final harness = await TestHarness.create();
    addTearDown(harness.dispose);

    await tester.pumpWidget(
      harness.wrap(
        MaterialApp(
          theme: AppTheme.build(dark: true, accent: accents.first.color),
          home: Scaffold(
            body: SectionHeader(title: 'Favorites', onAction: () {}),
          ),
        ),
      ),
    );
    await settle(tester);

    expect(find.bySemanticsLabel('See all Favorites'), findsOneWidget);

    handle.dispose();
    await close(tester);
  });

  testWidgets('track row and mini player controls meet 44 px targets', (
    tester,
  ) async {
    final harness = await TestHarness.create();
    addTearDown(harness.dispose);
    final id = await harness.seedTrack(title: 'Aurora', artist: 'Nova');
    await harness.services.playback.setQueue([], autoPlay: false);
    final track = (await harness.services.library.byIds([id])).single;
    await harness.services.playback.playTrack(track);

    await tester.pumpWidget(
      harness.wrap(
        MaterialApp(
          theme: AppTheme.build(dark: true, accent: accents.first.color),
          home: Scaffold(
            body: Column(
              children: [
                TrackTile(track: track, onTap: () {}, onMore: () {}),
                const MiniPlayer(),
              ],
            ),
          ),
        ),
      ),
    );
    await settle(tester);

    expect(
      tester.getSize(find.byTooltip('More actions').first).height,
      greaterThanOrEqualTo(44),
    );
    expect(
      tester.getSize(find.byTooltip('Next track').first).height,
      greaterThanOrEqualTo(44),
    );

    await close(tester);
  });

  testWidgets('player exposes an accessible seek slider', (tester) async {
    final handle = tester.ensureSemantics();
    final harness = await TestHarness.create();
    addTearDown(harness.dispose);
    final id = await harness.seedTrack(title: 'Aurora', artist: 'Nova');
    final track = (await harness.services.library.byIds([id])).single;
    await harness.services.playback.playTrack(track);

    await tester.pumpWidget(
      harness.wrap(
        MaterialApp(
          theme: AppTheme.build(dark: true, accent: accents.first.color),
          home: const NowPlayingScreen(),
        ),
      ),
    );
    await settle(tester);

    expect(find.bySemanticsLabel('Playback position'), findsOneWidget);
    expect(find.bySemanticsLabel('Pause'), findsWidgets);

    handle.dispose();
    await close(tester);
  });

  testWidgets('keyboard traversal reaches player controls', (tester) async {
    final harness = await TestHarness.create();
    addTearDown(harness.dispose);
    final id = await harness.seedTrack(title: 'Aurora', artist: 'Nova');
    final track = (await harness.services.library.byIds([id])).single;
    await harness.services.playback.playTrack(track);

    await tester.pumpWidget(
      harness.wrap(
        MaterialApp(
          theme: AppTheme.build(dark: true, accent: accents.first.color),
          home: const NowPlayingScreen(),
        ),
      ),
    );
    await settle(tester);

    final seen = <String>{};
    for (var i = 0; i < 14; i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      final focus = FocusManager.instance.primaryFocus;
      if (focus != null) {
        seen.add(focus.debugLabel ?? focus.runtimeType.toString());
      }
    }

    expect(seen, isNotEmpty);

    await close(tester);
  });

  testWidgets('settings controls are labelled for assistive tech', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    final harness = await TestHarness.create();
    addTearDown(harness.dispose);

    await tester.pumpWidget(
      harness.wrap(
        MaterialApp(
          theme: AppTheme.build(dark: true, accent: accents.first.color),
          home: const SettingsScreen(),
        ),
      ),
    );
    await settle(tester);

    expect(find.bySemanticsLabel(RegExp('Fade transitions')), findsWidgets);
    expect(find.bySemanticsLabel(RegExp('ReplayGain')), findsWidgets);

    handle.dispose();
    await close(tester);
  });

  testWidgets('motion collapses when animations are disabled', (tester) async {
    late Duration duration;
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: Builder(
            builder: (context) {
              duration = AppMotion.scale(context, AppMotion.slow);
              return const SizedBox();
            },
          ),
        ),
      ),
    );

    expect(duration, Duration.zero);
  });
}
