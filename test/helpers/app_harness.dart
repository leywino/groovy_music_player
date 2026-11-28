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
import 'package:groovy_music_player/data/backup_service.dart';
import 'package:groovy_music_player/data/history_repository.dart';
import 'package:groovy_music_player/data/library_repository.dart';
import 'package:groovy_music_player/data/media_source.dart';
import 'package:groovy_music_player/data/metadata_writer.dart';
import 'package:groovy_music_player/data/playlist_repository.dart';
import 'package:groovy_music_player/data/queue_session_repository.dart';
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
    final queueSessions = QueueSessionRepository(db);
    final scanner = ScanService(db, mediaSource, artwork);
    final scan = ScanController(scanner);
    final playback = PlaybackService(
      engine: FakeAudioEngine(),
      persistence: MemoryPersistence(),
      history: HistoryPlaybackAdapter(history),
      trackLoader: library.byIds,
    )..configure(fadeTransitions: false, replayGain: false);
    final handler = GroovyAudioHandler(playback, (_) => null);
    final backup = BackupService(
      db: db,
      library: library,
      playlists: playlists,
      settings: settings,
      playback: playback,
      queueSessions: QueueSessionRepository(db),
    );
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
      backup: backup,
      queueSessions: queueSessions,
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
    String? artworkKey,
    int? lastPlayedAt,
    int rating = 0,
    int trackNumber = 1,
    int discNumber = 1,
    int year = 2024,
    int sizeBytes = 5000000,
    String format = 'FLAC',
    int bitrate = 900000,
    int sampleRate = 44100,
    int channels = 2,
    String? lyrics,
  }) {
    final token = '$title ${artist.toLowerCase()}';
    final fileName = '${title.replaceAll(' ', '_')}.${format.toLowerCase()}';
    return db
        .into(db.tracks)
        .insert(
          TracksCompanion.insert(
            path: 'file:///music/$fileName',
            filePath: Value('/music/$fileName'),
            title: title,
            artist: Value(artist),
            album: Value(album),
            albumKey: Value('${artist.toLowerCase()}|${album.toLowerCase()}'),
            albumArtist: Value(artist),
            artistKey: Value(artist.toLowerCase()),
            genre: Value(genre),
            folderPath: Value('/music/$artist'),
            durationMs: Value(durationMs),
            sizeBytes: Value(sizeBytes),
            format: Value(format),
            bitrate: Value(bitrate),
            sampleRate: Value(sampleRate),
            channels: Value(channels),
            dateAdded: Value(DateTime(2024, 1, 1).millisecondsSinceEpoch),
            searchText: Value(token.toLowerCase()),
            playCount: Value(playCount),
            lastPlayedAt: Value(lastPlayedAt),
            rating: Value(rating),
            artworkKey: Value(artworkKey),
            trackNumber: Value(trackNumber),
            discNumber: Value(discNumber),
            year: Value(year),
            isFavorite: Value(favorite),
            lyrics: Value(lyrics),
          ),
        );
  }

  Future<void> markMissing(int trackId) async {
    await (db.update(db.tracks)..where((t) => t.id.equals(trackId))).write(
      const TracksCompanion(isMissing: Value(true)),
    );
  }

  /// Places fixture artwork in the cache under [key].
  void seedArtwork(String key, List<int> bytes) {
    File('${temp.path}/$key.jpg').writeAsBytesSync(bytes);
    services.artwork.useMemoryImage(key, Uint8List.fromList(bytes));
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
