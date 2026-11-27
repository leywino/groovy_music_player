import 'package:flutter_test/flutter_test.dart';
import 'package:groovy_music_player/app/groovy_app.dart';
import 'package:groovy_music_player/core/theme/app_theme.dart';
import 'package:groovy_music_player/features/player/now_playing_screen.dart';
import 'package:groovy_music_player/features/shell/app_shell.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/app_harness.dart';
import 'helpers/fakes.dart';

void main() {
  testWidgets('onboarding is shown until it is completed', (tester) async {
    final harness = await TestHarness.create(onboarded: false);
    addTearDown(harness.dispose);

    await tester.pumpWidget(harness.wrap(const GroovyApp()));
    await tester.pump();

    expect(find.text('Your music.\nYour rules.'), findsOneWidget);
    expect(find.byType(AppShell), findsNothing);

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 1));
  });

  testWidgets('shell exposes the five main destinations', (tester) async {
    final harness = await TestHarness.create();
    addTearDown(harness.dispose);

    await tester.pumpWidget(harness.wrap(const GroovyApp()));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.byType(AppShell), findsOneWidget);
    expect(find.text('Home'), findsWidgets);
    expect(find.text('Library'), findsWidgets);
    expect(find.text('Search'), findsWidgets);
    expect(find.text('Insights'), findsWidgets);
    expect(find.text('Settings'), findsWidgets);

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 1));
  });

  testWidgets('library navigation shows category tiles and empty songs', (
    tester,
  ) async {
    final harness = await TestHarness.create();
    addTearDown(harness.dispose);

    await tester.pumpWidget(harness.wrap(const GroovyApp()));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));

    await tester.tap(find.text('Library').last);
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Songs'), findsWidgets);
    expect(find.text('Albums'), findsOneWidget);
    expect(find.text('Artists'), findsOneWidget);

    await tester.tap(find.text('Songs').first);
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('No songs found'), findsOneWidget);

    await tester.pageBack();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));

    await tester.scrollUntilVisible(
      find.text('Folders'),
      220,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Genres'), findsOneWidget);
    expect(find.text('Folders'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 1));
  });

  testWidgets('now playing renders the current track and controls', (
    tester,
  ) async {
    final harness = await TestHarness.create();
    addTearDown(harness.dispose);
    await harness.services.playback.setQueue([
      testTrack(1, title: 'Aurora', artist: 'Nova'),
    ], autoPlay: false);

    await tester.pumpWidget(
      harness.wrap(
        MaterialApp(
          theme: AppTheme.build(dark: true, accent: accents.first.color),
          home: const NowPlayingScreen(),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Aurora'), findsOneWidget);
    expect(find.text('Nova'), findsOneWidget);
    expect(find.byIcon(Icons.play_arrow_rounded), findsWidgets);

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 1));
  });

  testWidgets('tapping library category opens albums screen', (tester) async {
    final harness = await TestHarness.create();
    addTearDown(harness.dispose);

    await tester.pumpWidget(harness.wrap(const GroovyApp()));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('Library').last);
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('Albums'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('No albums yet'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 1));
  });
}
