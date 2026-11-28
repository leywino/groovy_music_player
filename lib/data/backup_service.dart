// ignore_for_file: prefer_initializing_formals
import 'dart:convert';

import 'package:drift/drift.dart';

import '../core/db/groovy_database.dart';
import '../core/settings/settings.dart';
import '../domain/models.dart';
import '../domain/queue_session.dart';
import '../playback/playback_service.dart';
import 'library_repository.dart';
import 'playlist_repository.dart';
import 'queue_session_repository.dart';

class BackupFormatException implements Exception {
  const BackupFormatException(this.message);
  final String message;

  @override
  String toString() => message;
}

class BackupReport {
  const BackupReport({
    required this.tracksUpdated,
    required this.playlistsAdded,
    required this.historyAdded,
    required this.historySkipped,
    required this.queueRestored,
    required this.queuesAdded,
  });

  final int tracksUpdated;
  final int playlistsAdded;
  final int historyAdded;
  final int historySkipped;
  final bool queueRestored;
  final int queuesAdded;
}

/// Versioned, local-only backup of user state. Audio files are never included;
/// tracks are referenced by their playable path.
class BackupService {
  BackupService({
    required GroovyDatabase db,
    required LibraryRepository library,
    required PlaylistRepository playlists,
    required SettingsController settings,
    required PlaybackService playback,
    required QueueSessionRepository queueSessions,
  }) : _db = db,
       _library = library,
       _playlists = playlists,
       _settings = settings,
       _playback = playback,
       _queueSessions = queueSessions;

  final GroovyDatabase _db;
  final LibraryRepository _library;
  final PlaylistRepository _playlists;
  final SettingsController _settings;
  final PlaybackService _playback;
  final QueueSessionRepository _queueSessions;

  static const schemaVersion = 1;
  static const _app = 'groovy';

  Future<String> exportJson() async {
    final tracks = await _library.allTracks();
    final byId = {for (final t in tracks) t.id: t};
    final playlistRows = await _db.select(_db.playlists).get();
    final historyRows = await _db.select(_db.playHistory).get();

    final playlists = <Map<String, Object?>>[];
    for (final row in playlistRows) {
      final items = row.isSmart
          ? const <Track>[]
          : await _playlists.tracks(row.id);
      playlists.add({
        'name': row.name,
        'description': row.description,
        'smart': row.isSmart,
        'rules': row.rulesJson,
        'tracks': [
          for (final track in items)
            if (byId.containsKey(track.id)) track.path,
        ],
      });
    }

    final savedQueues = await _queueSessions.list();
    final snapshot = _playback.snapshot.value;
    final queue = _playback.queue
        .where((t) => byId.containsKey(t.id))
        .map((t) => t.path)
        .toList();

    return const JsonEncoder.withIndent('  ').convert({
      'app': _app,
      'version': schemaVersion,
      'createdAt': DateTime.now().toUtc().toIso8601String(),
      'settings': _settings.value.toJson(),
      'queue': {
        'paths': queue,
        'index': _playback.index,
        'positionMs': snapshot.position.inMilliseconds,
      },
      'tracks': [
        for (final t in tracks)
          {
            'path': t.path,
            'filePath': t.filePath,
            'favorite': t.isFavorite,
            'rating': t.rating,
            'playCount': t.playCount,
            'skipCount': t.skipCount,
            'lastPlayedAt': t.lastPlayedAt?.millisecondsSinceEpoch,
          },
      ],
      'playlists': playlists,
      'queues': [for (final session in savedQueues) session.toJson()],
      'history': [
        for (final h in historyRows)
          if (byId[h.trackId] case final track?)
            {
              'path': track.path,
              'startedAt': h.startedAt,
              'msPlayed': h.msPlayed,
              'completed': h.completed,
              'skipped': h.skipped,
            },
      ],
    });
  }

  Future<BackupReport> restoreJson(
    String raw, {
    bool restoreQueue = true,
  }) async {
    final Map<String, Object?> data;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, Object?>) {
        throw const BackupFormatException('Backup is not a JSON object.');
      }
      data = decoded;
    } catch (error) {
      if (error is BackupFormatException) rethrow;
      throw const BackupFormatException('Backup is not valid JSON.');
    }
    if (data['app'] != _app) {
      throw const BackupFormatException('This is not a Groovy backup.');
    }
    final version = (data['version'] as num?)?.toInt();
    if (version == null || version < 1 || version > schemaVersion) {
      throw BackupFormatException(
        'Unsupported backup version ${version ?? 'unknown'}.',
      );
    }

    final active = await _library.allTracks();
    final byPath = <String, Track>{};
    for (final track in active) {
      byPath[track.path] = track;
      if (track.filePath.isNotEmpty) byPath[track.filePath] = track;
    }

    var tracksUpdated = 0;
    final stats = _list(data['tracks']);
    await _db.transaction(() async {
      for (final entry in stats) {
        final map = _map(entry);
        final track =
            byPath[_string(map['path']) ?? ''] ??
            byPath[_string(map['filePath']) ?? ''];
        if (track == null) continue;
        final rating = (_integer(map['rating']) ?? 0).clamp(0, 5);
        await (_db.update(
          _db.tracks,
        )..where((t) => t.id.equals(track.id))).write(
          TracksCompanion(
            isFavorite: Value(_boolean(map['favorite'])),
            rating: Value(rating),
            playCount: Value(_integer(map['playCount']) ?? 0),
            skipCount: Value(_integer(map['skipCount']) ?? 0),
            lastPlayedAt: Value(_integer(map['lastPlayedAt'])),
          ),
        );
        tracksUpdated++;
      }
    });

    var historyAdded = 0;
    var historySkipped = 0;
    final existing = await _db.select(_db.playHistory).get();
    final seen = {
      for (final row in existing) '${row.trackId}|${row.startedAt}',
    };
    await _db.transaction(() async {
      for (final entry in _list(data['history'])) {
        final map = _map(entry);
        final track = byPath[_string(map['path']) ?? ''];
        final startedAt = _integer(map['startedAt']);
        if (track == null || startedAt == null) continue;
        if (!seen.add('${track.id}|$startedAt')) {
          historySkipped++;
          continue;
        }
        await _db
            .into(_db.playHistory)
            .insert(
              PlayHistoryCompanion.insert(
                trackId: track.id,
                startedAt: startedAt,
                msPlayed: Value(_integer(map['msPlayed']) ?? 0),
                completed: Value(_boolean(map['completed'])),
                skipped: Value(_boolean(map['skipped'])),
                sessionId: const Value('restored'),
              ),
            );
        historyAdded++;
      }
    });

    var queuesAdded = 0;
    for (final entry in _list(data['queues'])) {
      final SavedQueueSession? session;
      try {
        session = SavedQueueSession.fromJson(entry);
      } catch (_) {
        continue; // Skip a malformed saved queue, keep restoring the rest.
      }
      if (session == null || session.paths.isEmpty) continue;
      await _queueSessions.importSession(session);
      queuesAdded++;
    }

    var playlistsAdded = 0;
    for (final entry in _list(data['playlists'])) {
      final map = _map(entry);
      final name = (_string(map['name']) ?? '').trim();
      if (name.isEmpty) continue;
      final playlistId = await _playlists.create(
        name: await _uniquePlaylistName(name),
        description: _string(map['description']) ?? '',
        smart: _boolean(map['smart']),
        rules: SmartRules.decode(_string(map['rules'])),
      );
      final ids = <int>[];
      for (final path in _list(map['tracks'])) {
        final track = byPath[_string(path) ?? ''];
        if (track != null && !ids.contains(track.id)) ids.add(track.id);
      }
      if (ids.isNotEmpty) await _playlists.addTracks(playlistId, ids);
      playlistsAdded++;
    }

    var queueRestored = false;
    if (restoreQueue) {
      final queueMap = data['queue'];
      if (queueMap is Map) {
        final paths = [
          for (final p in _list(queueMap['paths'])) ?byPath[_string(p) ?? ''],
        ];
        if (paths.isNotEmpty) {
          final index = (_integer(queueMap['index']) ?? 0).clamp(
            0,
            paths.length - 1,
          );
          final position = Duration(
            milliseconds: _integer(queueMap['positionMs']) ?? 0,
          );
          await _playback.setQueue(
            paths,
            startIndex: index,
            initialPosition: position,
            autoPlay: false,
          );
          queueRestored = true;
        }
      }
    }

    final settingsMap = data['settings'];
    if (settingsMap is Map) {
      try {
        await _settings.restore(
          AppSettings.fromJson(Map<String, Object?>.from(settingsMap)),
        );
      } catch (_) {
        // A corrupt settings block must not invalidate restored library data.
      }
    }

    return BackupReport(
      tracksUpdated: tracksUpdated,
      playlistsAdded: playlistsAdded,
      historyAdded: historyAdded,
      historySkipped: historySkipped,
      queueRestored: queueRestored,
      queuesAdded: queuesAdded,
    );
  }

  Future<String> _uniquePlaylistName(String base) async {
    final rows = await _db.select(_db.playlists).get();
    final names = {for (final row in rows) row.name};
    if (!names.contains(base)) return base;
    var n = 2;
    while (names.contains('$base (restored $n)')) {
      n++;
    }
    return '$base (restored $n)';
  }

  static List<Object?> _list(Object? value) => value is List ? value : const [];

  static Map<String, Object?> _map(Object? value) {
    if (value is! Map) return const {};
    return <String, Object?>{
      for (final entry in value.entries)
        if (entry.key is String) entry.key as String: entry.value,
    };
  }

  static String? _string(Object? value) => value is String ? value : null;

  static int? _integer(Object? value) => value is num ? value.toInt() : null;

  static bool _boolean(Object? value) => value is bool ? value : false;
}
