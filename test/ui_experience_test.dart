import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:groovy_music_player/app/groovy_app.dart';
import 'package:groovy_music_player/core/theme/app_theme.dart';
import 'package:groovy_music_player/features/library/album_detail_screen.dart';
import 'package:groovy_music_player/features/player/mini_player.dart';
import 'package:groovy_music_player/features/player/now_playing_screen.dart';
import 'package:groovy_music_player/features/player/queue_sheet.dart';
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

  testWidgets('mini player persists on pushed library screens', (tester) async {
    final harness = await TestHarness.create();
    addTearDown(harness.dispose);
    await harness.seedTrack(title: 'Aurora', artist: 'Nova', album: 'Night');
    await harness.seedTrack(title: 'Comet', artist: 'Nova', album: 'Night');
    final tracks = await harness.services.library.allTracks();
    await harness.services.playback.setQueue(tracks, autoPlay: false);

    await tester.pumpWidget(
      harness.wrap(
        MaterialApp(
          theme: AppTheme.build(dark: true, accent: accents.first.color),
          home: const AlbumDetailScreen(albumKey: 'nova|night'),
        ),
      ),
    );
    await settle(tester);

    expect(find.byType(MiniPlayer), findsOneWidget);
    await tester.tap(
      find.descendant(
        of: find.byType(MiniPlayer),
        matching: find.text('Aurora'),
      ),
    );
    await settle(tester);

    expect(find.byType(NowPlayingScreen), findsOneWidget);
    // The previous route stays mounted under the non-opaque player, so assert
    // the mini player is no longer reachable rather than absent from the tree.
    expect(find.byType(MiniPlayer).hitTestable(), findsNothing);

    await close(tester);
  });

  testWidgets('mini player hides on the settings tab', (tester) async {
    final harness = await TestHarness.create();
    addTearDown(harness.dispose);
    await harness.seedTrack(title: 'Aurora', artist: 'Nova');
    final tracks = await harness.services.library.allTracks();
    await harness.services.playback.setQueue(tracks, autoPlay: false);

    await tester.pumpWidget(harness.wrap(const GroovyApp()));
    await settle(tester);
    expect(find.byType(MiniPlayer), findsOneWidget);

    await tester.tap(find.text('Settings').last);
    await settle(tester);

    expect(find.byType(MiniPlayer), findsNothing);

    await tester.tap(find.text('Home').last);
    await settle(tester);
    expect(find.byType(MiniPlayer), findsOneWidget);

    await close(tester);
  });

  testWidgets('mini player next control advances playback', (tester) async {
    final harness = await TestHarness.create();
    addTearDown(harness.dispose);
    await harness.seedTrack(title: 'Aurora', artist: 'Nova', album: 'Night');
    await harness.seedTrack(title: 'Comet', artist: 'Nova', album: 'Night');
    final tracks = await harness.services.library.allTracks();
    await harness.services.playback.setQueue(tracks, autoPlay: false);

    await tester.pumpWidget(
      harness.wrap(
        MaterialApp(
          theme: AppTheme.build(dark: true, accent: accents.first.color),
          home: const AlbumDetailScreen(albumKey: 'nova|night'),
        ),
      ),
    );
    await settle(tester);

    await tester.tap(
      find.descendant(
        of: find.byType(MiniPlayer),
        matching: find.byTooltip('Next track'),
      ),
    );
    await settle(tester);

    expect(harness.services.playback.index, 1);

    await close(tester);
  });

  testWidgets('queue clear requires confirmation', (tester) async {
    final harness = await TestHarness.create();
    addTearDown(harness.dispose);
    await harness.seedTrack(title: 'Aurora', artist: 'Nova');
    await harness.seedTrack(title: 'Comet', artist: 'Nova');
    final tracks = await harness.services.library.allTracks();
    await harness.services.playback.setQueue(tracks, autoPlay: false);

    await tester.pumpWidget(
      harness.wrap(
        MaterialApp(
          theme: AppTheme.build(dark: true, accent: accents.first.color),
          home: Consumer(
            builder: (context, ref, _) => Scaffold(
              body: Builder(
                builder: (context) => Center(
                  child: TextButton(
                    onPressed: () => showQueueSheet(context, ref),
                    child: const Text('Open queue'),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await settle(tester);
    await tester.tap(find.text('Open queue'));
    await settle(tester);

    await tester.tap(find.widgetWithText(TextButton, 'Clear'));
    await settle(tester);
    expect(find.text('Clear the queue?'), findsOneWidget);

    await tester.tap(find.widgetWithText(TextButton, 'Cancel'));
    await settle(tester);
    expect(harness.services.playback.queue, hasLength(2));

    await tester.tap(find.widgetWithText(TextButton, 'Clear'));
    await settle(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'Clear'));
    await settle(tester);

    expect(harness.services.playback.queue, isEmpty);

    await close(tester);
  });

  testWidgets('navigation exposes labelled tabs for screen readers', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    final harness = await TestHarness.create();
    addTearDown(harness.dispose);

    await tester.pumpWidget(harness.wrap(const GroovyApp()));
    await settle(tester);

    expect(find.bySemanticsLabel(RegExp('Home tab')), findsWidgets);
    expect(find.bySemanticsLabel(RegExp('Library tab')), findsWidgets);
    expect(find.bySemanticsLabel(RegExp('Settings tab')), findsWidgets);

    handle.dispose();
    await close(tester);
  });

  testWidgets('empty mini player collapses without leaving a gap', (
    tester,
  ) async {
    final harness = await TestHarness.create();
    addTearDown(harness.dispose);
    await harness.seedTrack(title: 'Aurora', artist: 'Nova', album: 'Night');

    await tester.pumpWidget(
      harness.wrap(
        MaterialApp(
          theme: AppTheme.build(dark: true, accent: accents.first.color),
          home: const AlbumDetailScreen(albumKey: 'nova|night'),
        ),
      ),
    );
    await settle(tester);

    expect(tester.getSize(find.byType(MiniPlayer)).height, 0);

    await close(tester);
  });
}
