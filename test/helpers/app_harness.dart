import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:groovy_music_player/app/app_services.dart';
import 'package:groovy_music_player/app/providers.dart';
import 'package:groovy_music_player/core/artwork/artwork_store.dart';
import 'package:groovy_music_player/core/db/groovy_database.dart';
import 'package:groovy_music_player/core/settings/settings.dart';
import 'package:groovy_music_player/data/history_repository.dart';
import 'package:groovy_music_player/data/library_repository.dart';
import 'package:groovy_music_player/data/media_source.dart';
import 'package:groovy_music_player/data/metadata_writer.dart';
import 'package:groovy_music_player/data/playlist_repository.dart';
import 'package:groovy_music_player/data/scan_service.dart';
import 'package:groovy_music_player/playback/audio_handler.dart';
import 'package:groovy_music_player/playback/equalizer.dart';
import 'package:groovy_music_player/playback/playback_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fakes.dart';

/// A platform-free AppServices graph used by widget tests.
///
/// Audio playback runs on [FakeAudioEngine], and the media source is empty so
/// no device APIs are touched.
class TestHarness {
  TestHarness._({required this.services, required this.temp, required this.db});

  final AppServices services;
  final Directory temp;
  final GroovyDatabase db;

  static Future<TestHarness> create({bool onboarded = true}) async {
    SharedPreferences.setMockInitialValues({
      'settings.v1': jsonEncode({
        'onboarded': onboarded,
        'fade': false,
        'theme': 'dark',
      }),
    });
    final prefs = await SharedPreferences.getInstance();
    final settings = SettingsController(prefs);
    final db = GroovyDatabase.memory();
    final temp = Directory.systemTemp.createTempSync('groovy_widget_');
    final artwork = ArtworkStore.forTesting(temp);
    final mediaSource = _EmptyMediaSource();
    final library = LibraryRepository(db);
    final playlists = PlaylistRepository(db);
    final history = HistoryRepository(db);
    final scanner = ScanService(db, mediaSource, artwork);
    final scan = ScanController(scanner);
    final playback = PlaybackService(
      engine: FakeAudioEngine(),
      persistence: MemoryPersistence(),
      history: HistoryPlaybackAdapter(history),
      trackLoader: library.byIds,
    )..configure(fadeTransitions: false, replayGain: false);
    final handler = GroovyAudioHandler(playback, (_) => null);
    final services = AppServices(
      prefs: prefs,
      settings: settings,
      db: db,
      artwork: artwork,
      mediaSource: mediaSource,
      library: library,
      playlists: playlists,
      history: history,
      scanner: scanner,
      scan: scan,
      playback: playback,
      handler: handler,
      equalizer: EqualizerController(),
      metadata: MetadataWriter(),
      musicDirectory: temp,
    );
    return TestHarness._(services: services, temp: temp, db: db);
  }

  Widget wrap(Widget child) => ProviderScope(
    overrides: [servicesProvider.overrideWithValue(services)],
    child: child,
  );

  Future<int> seedTrack({
    required String title,
    String artist = 'Artist',
    String album = 'Album',
    String genre = 'Rock',
    int playCount = 0,
    bool favorite = false,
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
          ),
        );
  }

  void dispose() {
    if (temp.existsSync()) temp.deleteSync(recursive: true);
  }
}

class _EmptyMediaSource implements MediaSource {
  @override
  bool get supportsIncremental => true;

  @override
  Future<List<ScannedTrack>> scan({
    required int sinceMs,
    void Function(int)? onProgress,
  }) async {
    onProgress?.call(0);
    return const [];
  }

  @override
  Future<Uint8List?> artworkFor(ScannedTrack track) async => null;
}
