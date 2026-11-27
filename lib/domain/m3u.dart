import 'dart:convert';

import '../domain/models.dart';

/// Minimal M3U/M3U8 support. Groovy exports portable extended M3U files and
/// imports plain or extended playlists without requiring a third-party codec.
String encodeM3u(Iterable<Track> tracks) {
  final out = StringBuffer('#EXTM3U\n');
  for (final track in tracks) {
    final seconds = track.duration.inSeconds;
    final label = [
      track.displayArtist,
      track.title,
    ].where((part) => part.isNotEmpty).join(' - ');
    out
      ..write('#EXTINF:$seconds,$label\n')
      ..write('${track.filePath.isNotEmpty ? track.filePath : track.path}\n');
  }
  return out.toString();
}

List<String> parseM3u(String contents) {
  final paths = <String>[];
  for (var line in const LineSplitter().convert(contents)) {
    line = line.replaceFirst('\uFEFF', '').trim();
    if (line.isEmpty || line.startsWith('#')) continue;
    if (line.toLowerCase().startsWith('file://')) {
      try {
        line = Uri.parse(line).toFilePath();
      } catch (_) {
        // Keep the original entry when it is not a valid file URI.
      }
    }
    paths.add(line);
  }
  return paths;
}

/// Matches playlist entries by full path first, then by file name. File names
/// are only used when they identify a single track in the local library.
List<int> resolveM3uTrackIds(List<String> entries, List<Track> library) {
  final byPath = <String, Track>{};
  final byName = <String, Set<Track>>{};
  for (final track in library) {
    for (final candidate in [track.path, track.filePath]) {
      if (candidate.isEmpty) continue;
      byPath[candidate] = track;
      final name = candidate.split(RegExp(r'[/\\]')).last.toLowerCase();
      byName.putIfAbsent(name, () => {}).add(track);
    }
  }
  final ids = <int>{};
  for (final entry in entries) {
    final track = byPath[entry];
    if (track != null) {
      ids.add(track.id);
      continue;
    }
    final name = entry.split(RegExp(r'[/\\]')).last.toLowerCase();
    final matches = byName[name];
    if (matches != null && matches.length == 1) ids.add(matches.first.id);
  }
  return ids.toList();
}
