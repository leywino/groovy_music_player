/// Timed or plain lyrics parsed from embedded text or an LRC string.
class ParsedLyrics {
  const ParsedLyrics({required this.lines, required this.synced});

  final List<LyricLine> lines;
  final bool synced;

  bool get isEmpty => lines.isEmpty;

  /// Index of the active timed line, or null for plain lyrics.
  int? indexAt(Duration position) {
    if (!synced || lines.isEmpty) return null;
    var active = 0;
    for (var i = 0; i < lines.length; i++) {
      final time = lines[i].time;
      if (time == null) continue;
      if (time <= position) {
        active = i;
      } else {
        break;
      }
    }
    return active;
  }
}

class LyricLine {
  const LyricLine({required this.text, this.time});

  final String text;
  final Duration? time;
}

final _timestamp = RegExp(
  r'\[(\d{1,2}):(\d{2})(?::(\d{2}))?(?:[.:](\d{1,3}))?\]',
);
final _offsetTag = RegExp(r'^\[offset:([+-]?\d+)\]$', caseSensitive: false);
final _metadataTag = RegExp(
  r'^\[(ar|ti|al|by|re|ve|length|au|encoding|offset):.*\]$',
  caseSensitive: false,
);

/// Parses LRC when timestamps are present, otherwise treats the text as plain
/// lyrics. Blank lines are dropped; LRC metadata tags are ignored.
ParsedLyrics parseLyrics(String? source) {
  final raw = source?.replaceAll('\r\n', '\n').replaceAll('\r', '\n').trim();
  if (raw == null || raw.isEmpty) {
    return const ParsedLyrics(lines: [], synced: false);
  }

  var offset = Duration.zero;
  final timed = <LyricLine>[];
  final plain = <String>[];
  var sawTimestamp = false;

  for (final line in raw.split('\n')) {
    final trimmed = line.trim();
    if (trimmed.isEmpty) continue;

    final offsetMatch = _offsetTag.firstMatch(trimmed);
    if (offsetMatch != null) {
      offset = Duration(milliseconds: int.tryParse(offsetMatch.group(1)!) ?? 0);
      continue;
    }
    if (_metadataTag.hasMatch(trimmed)) continue;

    final matches = _timestamp.allMatches(trimmed).toList();
    if (matches.isEmpty) {
      plain.add(trimmed);
      continue;
    }

    sawTimestamp = true;
    final text = trimmed.substring(matches.last.end).trim();
    if (text.isEmpty) continue;
    for (final match in matches) {
      final hasHours = match.group(3) != null;
      final first = int.parse(match.group(1)!);
      final second = int.parse(match.group(2)!);
      final hundredths = match.group(4);
      final fraction = hundredths == null
          ? 0
          : int.parse(hundredths.padRight(3, '0').substring(0, 3));
      final time = Duration(
        hours: hasHours ? first : 0,
        minutes: hasHours ? second : first,
        seconds: hasHours ? int.parse(match.group(3)!) : second,
        milliseconds: fraction,
      );
      timed.add(LyricLine(text: text, time: time + offset));
    }
  }

  if (sawTimestamp && timed.isNotEmpty) {
    timed.sort((a, b) => a.time!.compareTo(b.time!));
    return ParsedLyrics(lines: timed, synced: true);
  }

  return ParsedLyrics(
    lines: [for (final line in plain) LyricLine(text: line)],
    synced: false,
  );
}
