import 'package:flutter_test/flutter_test.dart';
import 'package:groovy_music_player/domain/lyrics.dart';

void main() {
  test('plain lyrics keep line order and report unsynced', () {
    final lyrics = parseLyrics('First line\n\nSecond line\r\nThird line');
    expect(lyrics.synced, isFalse);
    expect(lyrics.lines.map((l) => l.text), [
      'First line',
      'Second line',
      'Third line',
    ]);
    expect(lyrics.lines.every((l) => l.time == null), isTrue);
    expect(lyrics.indexAt(const Duration(seconds: 30)), isNull);
  });

  test('LRC timestamps sort and become active at the right position', () {
    final lyrics = parseLyrics(
      '[00:12.50]Second\n[00:00.00]First\n[00:24.00]Third',
    );
    expect(lyrics.synced, isTrue);
    expect(lyrics.lines.map((l) => l.text), ['First', 'Second', 'Third']);
    expect(lyrics.indexAt(Duration.zero), 0);
    expect(lyrics.indexAt(const Duration(seconds: 12)), 0);
    expect(lyrics.indexAt(const Duration(seconds: 12, milliseconds: 500)), 1);
    expect(lyrics.indexAt(const Duration(minutes: 5)), 2);
  });

  test('multiple timestamps and offset are applied', () {
    final lyrics = parseLyrics(
      '[offset:-500]\n[00:10.00][00:20.00]Chorus\n[00:15.00]Verse',
    );
    expect(lyrics.lines, hasLength(3));
    expect(lyrics.lines[0].time, const Duration(milliseconds: 9500));
    expect(lyrics.lines[1].time, const Duration(milliseconds: 14500));
    expect(lyrics.lines[2].time, const Duration(milliseconds: 19500));
  });

  test('hour timestamps and empty tags are handled', () {
    final lyrics = parseLyrics(
      '[ar:Someone]\n[01:02:03.250]Long\n[00:04]Short',
    );
    expect(lyrics.lines.map((l) => l.text), ['Short', 'Long']);
    expect(
      lyrics.lines[1].time,
      const Duration(hours: 1, minutes: 2, seconds: 3, milliseconds: 250),
    );
  });

  test('missing or metadata-only input yields empty lyrics', () {
    expect(parseLyrics(null).isEmpty, isTrue);
    expect(parseLyrics('   ').isEmpty, isTrue);
    expect(parseLyrics('[ar:Artist]\n[ti:Title]').isEmpty, isTrue);
  });
}
