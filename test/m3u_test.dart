import 'package:flutter_test/flutter_test.dart';
import 'package:groovy_music_player/domain/m3u.dart';

import 'helpers/fakes.dart';

void main() {
  test('encodes and parses extended M3U playlists', () {
    final tracks = [
      testTrack(1, title: 'Aurora', artist: 'Nova'),
      testTrack(2, title: 'Nova', artist: 'Aurora'),
    ];

    final encoded = encodeM3u(tracks);
    expect(encoded, startsWith('#EXTM3U'));
    expect(encoded, contains('#EXTINF:180,Nova - Aurora'));
    expect(parseM3u(encoded), tracks.map((t) => t.filePath).toList());
  });

  test('parses comments, BOM, blank lines and file URIs', () {
    const input =
        '\uFEFF#EXTM3U\r\n\r\n#EXTINF:10,A - B\r\nfile:///music/a.mp3\r\n';
    expect(parseM3u(input), ['/music/a.mp3']);
  });

  test('resolves paths first and unique file names as a fallback', () {
    final library = [
      testTrack(1, title: 'One'),
      testTrack(2, title: 'Two'),
      testTrack(3, title: 'Three'),
    ];

    final ids = resolveM3uTrackIds([
      library.first.filePath,
      '/elsewhere/2.mp3',
      '/other/3.mp3',
    ], library);

    expect(ids, unorderedEquals([1, 2, 3]));
  });
}
