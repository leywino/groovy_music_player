import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:groovy_music_player/app/groovy_app.dart';
import 'package:groovy_music_player/core/settings/settings.dart';
import 'package:groovy_music_player/core/theme/app_theme.dart';
import 'package:groovy_music_player/features/home/home_screen.dart';
import 'package:groovy_music_player/features/library/album_detail_screen.dart';
import 'package:groovy_music_player/features/library/artist_detail_screen.dart';
import 'package:groovy_music_player/features/library/tracks_screen.dart';
import 'package:groovy_music_player/features/player/queue_sheet.dart';
import 'package:groovy_music_player/features/playlists/playlists_screen.dart';
import 'package:groovy_music_player/features/search/search_screen.dart';
import 'package:groovy_music_player/features/settings/home_sections_screen.dart';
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

  testWidgets('album detail lists tracks and starts playback', (tester) async {
    final harness = await TestHarness.create();
    addTearDown(harness.dispose);
    await harness.seedTrack(title: 'Aurora', artist: 'Nova', album: 'Night');
    await harness.seedTrack(title: 'Comet', artist: 'Nova', album: 'Night');

    await tester.pumpWidget(
      harness.wrap(
        MaterialApp(
          theme: AppTheme.build(dark: true, accent: accents.first.color),
          home: const AlbumDetailScreen(albumKey: 'nova|night'),
        ),
      ),
    );
    await settle(tester);

    expect(find.text('Night'), findsWidgets);
    expect(find.text('Aurora'), findsOneWidget);
    expect(find.text('Comet'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.play_arrow_rounded).first);
    await settle(tester);
    expect(harness.services.playback.queue, hasLength(2));

    await close(tester);
  });

  testWidgets('artist detail exposes albums and popular tracks', (
    tester,
  ) async {
    final harness = await TestHarness.create();
    addTearDown(harness.dispose);
    await harness.seedTrack(
      title: 'Aurora',
      artist: 'Nova',
      album: 'Night',
      playCount: 5,
    );

    await tester.pumpWidget(
      harness.wrap(
        MaterialApp(
          theme: AppTheme.build(dark: true, accent: accents.first.color),
          home: const ArtistDetailScreen(artistKey: 'nova'),
        ),
      ),
    );
    await settle(tester);

    expect(find.text('Nova'), findsWidgets);
    expect(find.text('Night'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Aurora'),
      220,
      scrollable: find.byType(Scrollable).first,
    );
    await settle(tester);
    expect(find.text('Aurora'), findsWidgets);

    await close(tester);
  });

  testWidgets('search finds a seeded track', (tester) async {
    final harness = await TestHarness.create();
    addTearDown(harness.dispose);
    await harness.seedTrack(title: 'Aurora', artist: 'Nova', album: 'Night');

    await tester.pumpWidget(
      harness.wrap(
        MaterialApp(
          theme: AppTheme.build(dark: true, accent: accents.first.color),
          home: const SearchScreen(),
        ),
      ),
    );
    await settle(tester);

    await tester.enterText(find.byType(TextField).first, 'auro');
    await tester.pump(const Duration(milliseconds: 300));
    await settle(tester);

    expect(find.text('Aurora'), findsOneWidget);

    await close(tester);
  });

  testWidgets('playlist reports and removes unavailable tracks', (
    tester,
  ) async {
    final harness = await TestHarness.create();
    addTearDown(harness.dispose);
    final trackId = await harness.seedTrack(title: 'Gone');
    await harness.markMissing(trackId);
    final playlistId = await harness.services.playlists.create(name: 'Stale');
    await harness.services.playlists.addTracks(playlistId, [trackId]);

    await tester.pumpWidget(
      harness.wrap(
        MaterialApp(
          theme: AppTheme.build(dark: true, accent: accents.first.color),
          home: PlaylistDetailScreen(playlistId: playlistId),
        ),
      ),
    );
    await settle(tester);

    expect(find.text('1 unavailable track'), findsOneWidget);
    await tester.tap(find.text('Remove unavailable'));
    await settle(tester);

    expect(find.text('This playlist is empty'), findsOneWidget);
    expect((await harness.services.playlists.byId(playlistId))?.trackCount, 0);

    await close(tester);
  });

  testWidgets('home sections can be hidden and reordered', (tester) async {
    await tester.binding.setSurfaceSize(const Size(400, 2000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final harness = await TestHarness.create();
    addTearDown(harness.dispose);
    await harness.seedTrack(
      title: 'Aurora',
      artist: 'Nova',
      album: 'Night',
      favorite: true,
    );
    await harness.seedTrack(
      title: 'Comet',
      artist: 'Nova',
      album: 'Night',
      favorite: true,
    );

    await tester.pumpWidget(
      harness.wrap(
        MaterialApp(
          theme: AppTheme.build(dark: true, accent: accents.first.color),
          home: ValueListenableBuilder<AppSettings>(
            valueListenable: harness.services.settings,
            builder: (_, _, _) => HomeScreen(now: DateTime(2024, 3, 2, 10)),
          ),
        ),
      ),
    );
    await settle(tester);
    expect(find.text('Recently added'), findsOneWidget);
    expect(find.text('Favorites'), findsOneWidget);

    await harness.services.settings.setHomeSectionHidden(
      HomeSection.recentlyAdded,
      true,
    );
    await settle(tester);
    expect(find.text('Recently added'), findsNothing);

    final reordered = [
      HomeSection.favorites,
      ...harness.services.settings.value.homeSections.where(
        (section) => section != HomeSection.favorites,
      ),
    ];
    await harness.services.settings.setHomeSections(reordered);
    await settle(tester);
    expect(
      tester.getTopLeft(find.text('Favorites')).dy,
      lessThan(tester.getTopLeft(find.text('Albums for you')).dy),
    );

    await close(tester);
  });

  testWidgets('home sections screen toggles visibility', (tester) async {
    final harness = await TestHarness.create();
    addTearDown(harness.dispose);

    await tester.pumpWidget(
      harness.wrap(
        MaterialApp(
          theme: AppTheme.build(dark: true, accent: accents.first.color),
          home: const HomeSectionsScreen(),
        ),
      ),
    );
    await settle(tester);
    expect(find.text('Recently added'), findsOneWidget);

    await tester.tap(find.byType(Switch).at(2));
    await settle(tester);

    expect(
      harness.services.settings.value.hiddenHomeSections,
      contains(HomeSection.recentlyAdded),
    );
    expect(find.text('Hidden'), findsOneWidget);

    await close(tester);
  });

  testWidgets('theme selection updates settings', (tester) async {
    final harness = await TestHarness.create();
    addTearDown(harness.dispose);

    await tester.pumpWidget(harness.wrap(const GroovyApp()));
    await settle(tester);
    await tester.tap(find.text('Settings').last);
    await settle(tester);
    await tester.tap(find.text('Theme & personalization'));
    await settle(tester);
    await tester.tap(find.text('Light'));
    await settle(tester);

    expect(harness.services.settings.value.theme, ThemePreference.light);

    await close(tester);
  });

  testWidgets('track action sheet assigns a rating', (tester) async {
    final harness = await TestHarness.create();
    addTearDown(harness.dispose);
    await harness.seedTrack(title: 'Aurora', artist: 'Nova', album: 'Night');

    await tester.pumpWidget(
      harness.wrap(
        MaterialApp(
          theme: AppTheme.build(dark: true, accent: accents.first.color),
          home: const SongsScreen(),
        ),
      ),
    );
    await settle(tester);
    await tester.tap(find.byIcon(Icons.more_horiz_rounded).first);
    await settle(tester);
    await tester.tap(find.text('Rate track'));
    await settle(tester);
    await tester.tap(find.byTooltip('4 stars'));
    await settle(tester);

    final track = (await harness.services.library.allTracks()).single;
    expect(track.rating, 4);

    await close(tester);
  });

  testWidgets('swiping a queue row removes it', (tester) async {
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

    expect(find.text('Aurora'), findsOneWidget);
    await tester.timedDrag(
      find.text('Aurora'),
      const Offset(-500, 0),
      const Duration(milliseconds: 300),
    );
    await tester.pump(const Duration(seconds: 1));
    await settle(tester);

    expect(harness.services.playback.queue, hasLength(1));
    expect(find.text('Aurora'), findsNothing);

    await close(tester);
  });

  testWidgets('saves and restores a queue session', (tester) async {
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
    await tester.tap(find.byTooltip('Saved queues'));
    await settle(tester);

    expect(find.text('No saved queues'), findsOneWidget);
    await tester.tap(find.text('Save current'));
    await settle(tester);
    await tester.enterText(find.byType(TextField).last, 'Road trip');
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await settle(tester);
    expect(find.text('Road trip'), findsOneWidget);

    await harness.services.playback.clearQueue();
    await settle(tester);
    expect(harness.services.playback.queue, isEmpty);

    await tester.tap(find.byTooltip('Restore queue'));
    await settle(tester);
    expect(harness.services.playback.queue, hasLength(2));

    await close(tester);
  });
}
