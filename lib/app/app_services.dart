import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:audio_service/audio_service.dart';
import 'package:audio_session/audio_session.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/artwork/artwork_store.dart';
import '../core/db/groovy_database.dart';
import '../core/settings/settings.dart';
import '../data/backup_service.dart';
import '../data/history_repository.dart';
import '../data/library_repository.dart';
import '../data/media_source.dart';
import '../data/metadata_writer.dart';
import '../data/playlist_repository.dart';
import '../data/queue_session_repository.dart';
import '../data/scan_service.dart';
import '../playback/audio_engine.dart';
import '../playback/audio_handler.dart';
import '../playback/equalizer.dart';
import '../playback/playback_service.dart';

class PrefsPlaybackPersistence implements PlaybackPersistence {
  PrefsPlaybackPersistence(this._prefs);
  final SharedPreferences _prefs;
  static const _key = 'playback.state.v1';

  @override
  Future<Map<String, dynamic>?> read() async {
    final raw = _prefs.getString(_key);
    if (raw == null) return null;
    try {
      return jsonDecode(raw) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> write(Map<String, dynamic> state) =>
      _prefs.setString(_key, jsonEncode(state));

  @override
  Future<void> clear() => _prefs.remove(_key);
}

class HistoryPlaybackAdapter implements PlaybackHistory {
  HistoryPlaybackAdapter(this._repo);
  final HistoryRepository _repo;

  @override
  Future<int> recordStart(int trackId) =>
      _repo.recordStart(trackId, 'playback');

  @override
  Future<void> updateProgress(int historyId, int msPlayed) =>
      _repo.updateProgress(historyId, msPlayed);

  @override
  Future<void> finish(
    int historyId, {
    required int msPlayed,
    required bool completed,
    required bool skipped,
    int? trackId,
  }) => _repo.finish(
    historyId,
    msPlayed: msPlayed,
    completed: completed,
    skipped: skipped,
    trackId: trackId,
  );
}

class ScanController extends ChangeNotifier {
  ScanController(this._service);
  final ScanService _service;

  ScanProgress? progress;
  ScanReport? lastReport;
  String? error;
  bool get running => _service.isRunning;

  Future<void> run({bool full = false}) async {
    if (_service.isRunning) return;
    error = null;
    notifyListeners();
    try {
      lastReport = await _service.scan(
        full: full,
        onProgress: (p) {
          progress = p;
          notifyListeners();
        },
      );
    } catch (e) {
      error = e.toString();
    } finally {
      progress = null;
      notifyListeners();
    }
  }

  void cancel() => _service.cancel();
}

class AppServices {
  AppServices({
    required this.prefs,
    required this.settings,
    required this.db,
    required this.artwork,
    required this.mediaSource,
    required this.library,
    required this.playlists,
    required this.history,
    required this.scanner,
    required this.scan,
    required this.playback,
    required this.handler,
    required this.equalizer,
    required this.metadata,
    required this.backup,
    required this.queueSessions,
    required this.musicDirectory,
  });

  final SharedPreferences prefs;
  final SettingsController settings;
  final GroovyDatabase db;
  final ArtworkStore artwork;
  final MediaSource mediaSource;
  final LibraryRepository library;
  final PlaylistRepository playlists;
  final HistoryRepository history;
  final ScanService scanner;
  final ScanController scan;
  final PlaybackService playback;
  final GroovyAudioHandler handler;
  final EqualizerController equalizer;
  final MetadataWriter metadata;
  final BackupService backup;
  final QueueSessionRepository queueSessions;
  final Directory musicDirectory;

  static Future<AppServices> bootstrap() async {
    final prefs = await SharedPreferences.getInstance();
    final audioSession = await AudioSession.instance;
    await audioSession.configure(AudioSessionConfiguration.music());
    final settings = SettingsController(prefs);
    final db = await GroovyDatabase.open();
    final artwork = await ArtworkStore.open();
    final support = await getApplicationSupportDirectory();
    final musicDirectory = Directory(p.join(support.path, 'music'));
    await musicDirectory.create(recursive: true);
    final documents = await getApplicationDocumentsDirectory();

    final MediaSource mediaSource;
    if (Platform.isAndroid) {
      mediaSource = AndroidMediaSource();
    } else {
      mediaSource = DirectoryMediaSource([documents, musicDirectory]);
    }

    final library = LibraryRepository(db);
    final playlists = PlaylistRepository(db);
    final history = HistoryRepository(db);
    final queueSessions = QueueSessionRepository(db);
    final scanner = ScanService(
      db,
      mediaSource,
      artwork,
      excludedFolders: () => settings.value.excludedFolders,
    );
    final scan = ScanController(scanner);

    final persistence = PrefsPlaybackPersistence(prefs);
    final engine = JustAudioEngine();
    final playback = PlaybackService(
      engine: engine,
      persistence: persistence,
      history: HistoryPlaybackAdapter(history),
      trackLoader: library.byIds,
    );
    playback.configure(
      fadeTransitions: settings.value.fadeTransitions,
      replayGain: settings.value.replayGain,
    );
    await playback.setSpeed(settings.value.speed);

    final handler = await AudioService.init(
      builder: () => GroovyAudioHandler(
        playback,
        (track) => artwork.notificationUriFor(track.artworkKey),
      ),
      config: const AudioServiceConfig(
        androidNotificationChannelId: 'com.leywin.groovy.playback',
        androidNotificationChannelName: 'Playback',
        androidNotificationChannelDescription: 'Groovy playback controls',
        androidNotificationOngoing: true,
        androidStopForegroundOnPause: true,
        androidNotificationIcon: 'mipmap/ic_launcher',
        androidShowNotificationBadge: false,
        preloadArtwork: true,
      ),
    );

    final equalizer = EqualizerController();
    playback.sessionIdStream
        .where((id) => id != null)
        .cast<int>()
        .listen(equalizer.attachSession);
    settings.addListener(() {
      playback.configure(
        fadeTransitions: settings.value.fadeTransitions,
        replayGain: settings.value.replayGain,
      );
    });

    unawaited(handler.restoreQueue());

    // The FileProvider URI is private to the app; grant SystemUI read access
    // once per artwork key so its media card can decode the same image.
    String? grantedArtworkKey;
    void grantNotificationArtwork() {
      final key = playback.current?.artworkKey;
      if (!Platform.isAndroid || key == grantedArtworkKey) return;
      grantedArtworkKey = key;
      final uri = artwork.notificationUriFor(key);
      if (uri == null) return;
      unawaited(
        const MethodChannel('groovy/media')
            .invokeMethod<bool>('grantArtworkRead', {'uri': uri.toString()})
            .catchError((_) => false),
      );
    }

    playback.snapshot.addListener(grantNotificationArtwork);
    grantNotificationArtwork();

    final backup = BackupService(
      db: db,
      library: library,
      playlists: playlists,
      settings: settings,
      playback: playback,
      queueSessions: queueSessions,
    );

    return AppServices(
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
      equalizer: equalizer,
      metadata: MetadataWriter(),
      backup: backup,
      queueSessions: queueSessions,
      musicDirectory: musicDirectory,
    );
  }

  bool get canImportFiles => Platform.isIOS;

  Future<bool> hasAudioPermission() async {
    if (!Platform.isAndroid) return true;
    final audio = await Permission.audio.status;
    if (audio.isGranted || audio.isLimited) return true;
    // Android 12 and below expose audio through the storage permission.
    final storage = await Permission.storage.status;
    return storage.isGranted || storage.isLimited;
  }

  Future<bool> requestAudioPermission() async {
    if (!Platform.isAndroid) return true;
    final status = await Permission.audio.request();
    if (status.isGranted || status.isLimited) {
      // Android 13+ needs a separate grant before the playback notification
      // can appear. A denial here does not block library access or playback.
      if (await Permission.notification.isDenied) {
        await Permission.notification.request();
      }
      return true;
    }
    // Android 12 and below surface audio access through storage permission.
    final storage = await Permission.storage.request();
    return storage.isGranted;
  }

  /// iOS: copies user-selected audio into the app's music folder. This is the
  /// only durable way for sandboxed apps to keep picked files across launches.
  Future<int> importFiles() async {
    final files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const [
        'mp3',
        'flac',
        'm4a',
        'aac',
        'ogg',
        'opus',
        'wav',
        'aiff',
        'ape',
      ],
    );
    if (files.isEmpty) return 0;
    var imported = 0;
    for (final file in files) {
      try {
        final name = p.basename(file.name);
        var target = p.join(musicDirectory.path, name);
        var counter = 1;
        while (await File(target).exists()) {
          final base = p.basenameWithoutExtension(name);
          target = p.join(
            musicDirectory.path,
            '$base (${counter++})${p.extension(name)}',
          );
        }
        final sink = File(target).openWrite();
        await sink.addStream(file.readAsByteStream());
        await sink.close();
        imported++;
      } catch (_) {
        // Skip files that cannot be copied (e.g. provider revoked access).
      }
    }
    if (imported > 0) await settings.markImported();
    return imported;
  }
}
