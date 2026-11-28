import 'dart:convert';

import 'package:drift/drift.dart';

import '../core/db/groovy_database.dart';
import '../domain/models.dart';
import '../domain/queue_session.dart';

/// Stores named queue snapshots in the app metadata table.
///
/// Paths are stored instead of row ids so sessions survive library rescans and
/// database rebuilds. Restoring skips unavailable tracks and clamps the index.
class QueueSessionRepository {
  QueueSessionRepository(this._db);

  static const _key = 'saved_queues.v1';
  final GroovyDatabase _db;

  Stream<List<SavedQueueSession>> watch() {
    return (_db.select(
      _db.appMeta,
    )..where((t) => t.key.equals(_key))).watchSingleOrNull().map(_decode);
  }

  Future<List<SavedQueueSession>> list() async {
    final row = await (_db.select(
      _db.appMeta,
    )..where((t) => t.key.equals(_key))).getSingleOrNull();
    return _decode(row);
  }

  Future<void> save({
    required String name,
    required List<Track> tracks,
    required int index,
    required int positionMs,
  }) async {
    if (tracks.isEmpty) return;
    final sessions = await list();
    final session = SavedQueueSession(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      name: name.trim(),
      paths: tracks.map((t) => t.path).toList(),
      index: index.clamp(0, tracks.length - 1),
      positionMs: positionMs,
      savedAt: DateTime.now(),
    );
    await _write([session, ...sessions].take(50).toList());
  }

  Future<void> importSession(SavedQueueSession session) async {
    final sessions = await list();
    final names = {for (final s in sessions) s.name};
    var name = session.name.trim();
    if (name.isEmpty) name = 'Restored queue';
    if (names.contains(name)) {
      var n = 2;
      while (names.contains('$name (restored $n)')) {
        n++;
      }
      name = '$name (restored $n)';
    }
    final imported = SavedQueueSession(
      id: 'restored-${DateTime.now().microsecondsSinceEpoch}-${sessions.length}',
      name: name,
      paths: session.paths,
      index: session.index,
      positionMs: session.positionMs,
      savedAt: DateTime.now(),
    );
    await _write([imported, ...sessions].take(50).toList());
  }

  Future<void> delete(String id) async {
    final sessions = await list();
    await _write(sessions.where((s) => s.id != id).toList());
  }

  Future<ResolvedQueue> resolve(SavedQueueSession session) async {
    final byPath = <String, Track>{};
    for (var start = 0; start < session.paths.length; start += 500) {
      final end = (start + 500).clamp(0, session.paths.length);
      final batch = session.paths.sublist(start, end);
      final rows = await (_db.select(
        _db.tracks,
      )..where((t) => t.path.isIn(batch) & t.isMissing.equals(false))).get();
      for (final row in rows) {
        byPath[row.path] = Track.fromRow(row);
      }
    }
    final tracks = <Track>[];
    final indexes = <int>[];
    for (var i = 0; i < session.paths.length; i++) {
      final track = byPath[session.paths[i]];
      if (track == null) continue;
      tracks.add(track);
      indexes.add(i);
    }
    if (tracks.isEmpty) {
      return const ResolvedQueue(tracks: [], index: 0, positionMs: 0);
    }
    var index = indexes.indexWhere((i) => i >= session.index);
    if (index < 0) index = tracks.length - 1;
    final currentPath = session.paths[session.index];
    final keptPosition = tracks[index].path == currentPath;
    return ResolvedQueue(
      tracks: tracks,
      index: index,
      positionMs: keptPosition ? session.positionMs : 0,
    );
  }

  List<SavedQueueSession> _decode(AppMetaRow? row) {
    if (row == null) return const [];
    try {
      final raw = jsonDecode(row.value);
      if (raw is! List) return const [];
      return [for (final item in raw) ?SavedQueueSession.fromJson(item)];
    } on FormatException {
      return const [];
    }
  }

  Future<void> _write(List<SavedQueueSession> sessions) async {
    await _db
        .into(_db.appMeta)
        .insertOnConflictUpdate(
          AppMetaCompanion.insert(
            key: _key,
            value: jsonEncode([
              for (final session in sessions) session.toJson(),
            ]),
          ),
        );
  }
}
