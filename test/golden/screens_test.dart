import 'package:flutter_test/flutter_test.dart';
import 'package:groovy_music_player/app/groovy_app.dart';
import 'package:groovy_music_player/features/equalizer/equalizer_screen.dart';
import 'package:groovy_music_player/features/home/home_screen.dart';
import 'package:groovy_music_player/features/insights/insights_screen.dart';
import 'package:groovy_music_player/features/library/album_detail_screen.dart';
import 'package:groovy_music_player/features/library/artist_detail_screen.dart';
import 'package:groovy_music_player/features/library/library_management_screen.dart';
import 'package:groovy_music_player/features/library/library_screen.dart';
import 'package:groovy_music_player/features/library/tracks_screen.dart';
import 'package:groovy_music_player/features/metadata/metadata_editor_screen.dart';
import 'package:groovy_music_player/features/metadata/track_info_screen.dart';
import 'package:groovy_music_player/features/player/lyrics_screen.dart';
import 'package:groovy_music_player/features/player/now_playing_screen.dart';
import 'package:groovy_music_player/features/playlists/playlists_screen.dart';
import 'package:groovy_music_player/features/search/search_screen.dart';
import 'package:groovy_music_player/features/settings/settings_screen.dart';
import 'package:groovy_music_player/core/settings/settings.dart';
import 'package:groovy_music_player/features/settings/home_sections_screen.dart';
import 'package:groovy_music_player/features/settings/theme_screen.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/app_harness.dart';
import 'helpers/fixtures.dart';
import 'helpers/golden_harness.dart';

void main() {
  setUpAll(loadGoldenFonts);

  Future<TestHarness> rich(WidgetTester tester) async {
    final harness = await TestHarness.create();
    addTearDown(harness.dispose);
    await seedRichLibrary(harness);
    return harness;
  }

  testWidgets('onboarding', (tester) async {
    await setViewport(tester);
    final harness = await TestHarness.create(onboarded: false);
    addTearDown(harness.dispose);
    await tester.pumpWidget(goldenRoot(harness, const GroovyApp()));
    await settleGolden(tester);
    await expectGolden(tester, 'onboarding');
    await closeGolden(tester);
  });

  testWidgets('home populated', (tester) async {
    await setViewport(tester);
    final harness = await rich(tester);
    await tester.pumpWidget(
      goldenApp(harness, HomeScreen(now: DateTime(2024, 1, 20, 21))),
    );
    await settleGolden(tester);
    await expectGolden(tester, 'home_dark');
    await closeGolden(tester);
  });

  testWidgets('home light compact', (tester) async {
    await setViewport(tester, size: phoneCompact);
    final harness = await rich(tester);
    await tester.pumpWidget(
      goldenApp(
        harness,
        HomeScreen(now: DateTime(2024, 1, 20, 9)),
        dark: false,
      ),
    );
    await settleGolden(tester);
    await expectGolden(tester, 'home_light_compact');
    await closeGolden(tester);
  });

  testWidgets('home large text', (tester) async {
    await setViewport(tester, size: phoneCompact);
    final harness = await rich(tester);
    await tester.pumpWidget(
      goldenApp(
        harness,
        HomeScreen(now: DateTime(2024, 1, 20, 21)),
        textScale: 1.3,
      ),
    );
    await settleGolden(tester);
    await expectGolden(tester, 'home_text_130');
    await closeGolden(tester);
  });

  testWidgets('library index', (tester) async {
    await setViewport(tester);
    final harness = await rich(tester);
    await tester.pumpWidget(goldenApp(harness, const LibraryScreen()));
    await settleGolden(tester);
    await expectGolden(tester, 'library');
    await closeGolden(tester);
  });

  testWidgets('songs list', (tester) async {
    await setViewport(tester);
    final harness = await rich(tester);
    await tester.pumpWidget(goldenApp(harness, const SongsScreen()));
    await settleGolden(tester);
    await expectGolden(tester, 'songs');
    await closeGolden(tester);
  });

  testWidgets('albums grid', (tester) async {
    await setViewport(tester);
    final harness = await rich(tester);
    await tester.pumpWidget(goldenApp(harness, const AlbumsScreen()));
    await settleGolden(tester);
    await expectGolden(tester, 'albums');
    await closeGolden(tester);
  });

  testWidgets('artists list', (tester) async {
    await setViewport(tester);
    final harness = await rich(tester);
    await tester.pumpWidget(goldenApp(harness, const ArtistsScreen()));
    await settleGolden(tester);
    await expectGolden(tester, 'artists');
    await closeGolden(tester);
  });

  testWidgets('genres list', (tester) async {
    await setViewport(tester);
    final harness = await rich(tester);
    await tester.pumpWidget(goldenApp(harness, const GenresScreen()));
    await settleGolden(tester);
    await expectGolden(tester, 'genres');
    await closeGolden(tester);
  });

  testWidgets('folders list', (tester) async {
    await setViewport(tester);
    final harness = await rich(tester);
    await tester.pumpWidget(goldenApp(harness, const FoldersScreen()));
    await settleGolden(tester);
    await expectGolden(tester, 'folders');
    await closeGolden(tester);
  });

  testWidgets('playlists list', (tester) async {
    await setViewport(tester);
    final harness = await rich(tester);
    await tester.pumpWidget(goldenApp(harness, const PlaylistsScreen()));
    await settleGolden(tester);
    await expectGolden(tester, 'playlists');
    await closeGolden(tester);
  });

  testWidgets('album detail', (tester) async {
    await setViewport(tester);
    final harness = await rich(tester);
    await tester.pumpWidget(
      goldenApp(
        harness,
        const AlbumDetailScreen(albumKey: 'm83|hurry up, we are dreaming'),
      ),
    );
    await settleGolden(tester);
    await expectGolden(tester, 'album_detail');
    await closeGolden(tester);
  });

  testWidgets('artist detail', (tester) async {
    await setViewport(tester);
    final harness = await rich(tester);
    await tester.pumpWidget(
      goldenApp(harness, const ArtistDetailScreen(artistKey: 'm83')),
    );
    await settleGolden(tester);
    await expectGolden(tester, 'artist_detail');
    await closeGolden(tester);
  });

  testWidgets('now playing', (tester) async {
    await setViewport(tester);
    final harness = await rich(tester);
    final tracks = await harness.services.library.allTracks();
    await harness.services.playback.setQueue(tracks, startIndex: 3);
    await tester.pumpWidget(goldenApp(harness, const NowPlayingScreen()));
    await settleGolden(tester);
    await expectGolden(tester, 'now_playing');
    await closeGolden(tester);
  });

  testWidgets('queue sheet', (tester) async {
    await setViewport(tester);
    final harness = await rich(tester);
    final tracks = await harness.services.library.allTracks();
    await harness.services.playback.setQueue(tracks, startIndex: 3);
    await tester.pumpWidget(goldenApp(harness, const NowPlayingScreen()));
    await settleGolden(tester);
    await tester.tap(find.byIcon(Icons.queue_music_rounded));
    await settleGolden(tester);
    await expectGolden(tester, 'queue_sheet');
    await closeGolden(tester);
  });

  testWidgets('search results', (tester) async {
    await setViewport(tester);
    final harness = await rich(tester);
    await tester.pumpWidget(goldenApp(harness, const SearchScreen()));
    await settleGolden(tester);
    await tester.enterText(find.byType(TextField).first, 'm83');
    await tester.pump(const Duration(milliseconds: 300));
    await settleGolden(tester);
    await expectGolden(tester, 'search_results');
    await closeGolden(tester);
  });

  testWidgets('search empty', (tester) async {
    await setViewport(tester);
    final harness = await rich(tester);
    await tester.pumpWidget(goldenApp(harness, const SearchScreen()));
    await settleGolden(tester);
    await tester.enterText(find.byType(TextField).first, 'zzzzzz');
    await tester.pump(const Duration(milliseconds: 300));
    await settleGolden(tester);
    await expectGolden(tester, 'search_empty');
    await closeGolden(tester);
  });

  testWidgets('insights', (tester) async {
    await setViewport(tester, size: phoneLarge);
    final harness = await rich(tester);
    await tester.pumpWidget(goldenApp(harness, const InsightsScreen()));
    await settleGolden(tester);
    await tester.tap(find.text('All time'));
    await settleGolden(tester);
    await expectGolden(tester, 'insights');
    await closeGolden(tester);
  });

  testWidgets('settings', (tester) async {
    await setViewport(tester);
    final harness = await rich(tester);
    await tester.pumpWidget(goldenApp(harness, const SettingsScreen()));
    await settleGolden(tester);
    await expectGolden(tester, 'settings');
    await closeGolden(tester);
  });

  testWidgets('theme customization', (tester) async {
    await setViewport(tester);
    final harness = await rich(tester);
    await tester.pumpWidget(goldenApp(harness, const ThemeScreen()));
    await settleGolden(tester);
    await expectGolden(tester, 'theme');
    await closeGolden(tester);
  });

  testWidgets('home sections', (tester) async {
    await setViewport(tester);
    final harness = await rich(tester);
    await harness.services.settings.setHomeSectionHidden(
      HomeSection.insights,
      true,
    );
    await tester.pumpWidget(goldenApp(harness, const HomeSectionsScreen()));
    await settleGolden(tester);
    await expectGolden(tester, 'home_sections');
    await closeGolden(tester);
  });

  testWidgets('equalizer unavailable', (tester) async {
    await setViewport(tester);
    final harness = await rich(tester);
    await tester.pumpWidget(goldenApp(harness, const EqualizerScreen()));
    await settleGolden(tester);
    await expectGolden(tester, 'equalizer');
    await closeGolden(tester);
  });

  testWidgets('track info', (tester) async {
    await setViewport(tester);
    final harness = await rich(tester);
    final track = (await harness.services.library.allTracks()).first;
    await tester.pumpWidget(goldenApp(harness, TrackInfoScreen(track: track)));
    await settleGolden(tester);
    await expectGolden(tester, 'track_info');
    await closeGolden(tester);
  });

  testWidgets('metadata editor', (tester) async {
    await setViewport(tester);
    final harness = await rich(tester);
    final track = (await harness.services.library.allTracks()).first;
    await tester.pumpWidget(
      goldenApp(harness, MetadataEditorScreen(track: track)),
    );
    await settleGolden(tester);
    await expectGolden(tester, 'metadata_editor');
    await closeGolden(tester);
  });

  testWidgets('library management', (tester) async {
    await setViewport(tester, size: phoneLarge);
    final harness = await rich(tester);
    await harness.services.settings.excludeFolder('/music/Harbor');
    await tester.pumpWidget(
      goldenApp(harness, const LibraryManagementScreen()),
    );
    await settleGolden(tester);
    await expectGolden(tester, 'library_management');
    await closeGolden(tester);
  });

  testWidgets('smart playlist editor', (tester) async {
    await setViewport(tester, size: phoneLarge);
    final harness = await rich(tester);
    await tester.pumpWidget(
      goldenApp(harness, const SmartPlaylistEditorScreen()),
    );
    await settleGolden(tester);
    await expectGolden(tester, 'smart_playlist_editor');
    await closeGolden(tester);
  });

  testWidgets('tablet library', (tester) async {
    await setViewport(tester, size: tablet, pixelRatio: 2);
    final harness = await rich(tester);
    await tester.pumpWidget(goldenApp(harness, const SongsScreen()));
    await settleGolden(tester);
    await expectGolden(tester, 'songs_tablet');
    await closeGolden(tester);
  });

  testWidgets('now playing landscape', (tester) async {
    await setViewport(tester, size: const Size(852, 393));
    final harness = await rich(tester);
    final tracks = await harness.services.library.allTracks();
    await harness.services.playback.setQueue(tracks, startIndex: 3);
    await tester.pumpWidget(goldenApp(harness, const NowPlayingScreen()));
    await settleGolden(tester);
    await expectGolden(tester, 'now_playing_landscape');
    await closeGolden(tester);
  });

  testWidgets('home landscape', (tester) async {
    await setViewport(tester, size: const Size(852, 393));
    final harness = await rich(tester);
    await tester.pumpWidget(
      goldenApp(harness, HomeScreen(now: DateTime(2024, 1, 20, 21))),
    );
    await settleGolden(tester);
    await expectGolden(tester, 'home_landscape');
    await closeGolden(tester);
  });

  testWidgets('songs large text', (tester) async {
    await setViewport(tester, size: phoneCompact);
    final harness = await rich(tester);
    await tester.pumpWidget(
      goldenApp(harness, const SongsScreen(), textScale: 1.3),
    );
    await settleGolden(tester);
    await expectGolden(tester, 'songs_text_130');
    await closeGolden(tester);
  });

  testWidgets('album detail with mini player', (tester) async {
    await setViewport(tester);
    final harness = await rich(tester);
    final tracks = await harness.services.library.allTracks();
    await harness.services.playback.setQueue(tracks, startIndex: 3);
    await tester.pumpWidget(
      goldenApp(
        harness,
        const AlbumDetailScreen(albumKey: 'm83|hurry up, we are dreaming'),
      ),
    );
    await settleGolden(tester);
    await expectGolden(tester, 'album_detail_player');
    await closeGolden(tester);
  });

  testWidgets('lyrics', (tester) async {
    await setViewport(tester);
    final harness = await rich(tester);
    final tracks = await harness.services.library.allTracks();
    final track = tracks.firstWhere((t) => t.title == 'Midnight City');
    await harness.services.playback.setQueue(
      tracks,
      startIndex: tracks.indexOf(track),
    );
    await harness.services.playback.seek(const Duration(seconds: 40));
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpWidget(goldenApp(harness, LyricsScreen(track: track)));
    await settleGolden(tester);
    await expectGolden(tester, 'lyrics');
    await closeGolden(tester);
  });
}
