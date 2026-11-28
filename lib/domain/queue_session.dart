import 'dart:convert';

import 'models.dart';

/// A named snapshot of the playback queue.
class SavedQueueSession {
  const SavedQueueSession({
    required this.id,
    required this.name,
    required this.paths,
    required this.index,
    required this.positionMs,
    required this.savedAt,
  });

  final String id;
  final String name;
  final List<String> paths;
  final int index;
  final int positionMs;
  final DateTime savedAt;

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'paths': paths,
    'index': index,
    'positionMs': positionMs,
    'savedAt': savedAt.millisecondsSinceEpoch,
  };

  static SavedQueueSession? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final id = raw['id'];
    final name = raw['name'];
    final paths = raw['paths'];
    final savedAt = raw['savedAt'];
    if (id is! String || name is! String || paths is! List || savedAt is! int) {
      return null;
    }
    final cleanPaths = paths.whereType<String>().toList();
    if (cleanPaths.isEmpty) return null;
    return SavedQueueSession(
      id: id,
      name: name,
      paths: cleanPaths,
      index: (raw['index'] as int? ?? 0).clamp(0, cleanPaths.length - 1),
      positionMs: raw['positionMs'] as int? ?? 0,
      savedAt: DateTime.fromMillisecondsSinceEpoch(savedAt),
    );
  }

  static SavedQueueSession? fromJsonString(String raw) {
    try {
      return fromJson(jsonDecode(raw));
    } on FormatException {
      return null;
    }
  }
}

/// Queue contents resolved against the current library.
class ResolvedQueue {
  const ResolvedQueue({
    required this.tracks,
    required this.index,
    required this.positionMs,
  });

  final List<Track> tracks;
  final int index;
  final int positionMs;
}
