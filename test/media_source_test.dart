import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:groovy_music_player/data/media_source.dart';

ScannedTrack trackIn(String folder, {Uint8List? embedded}) => ScannedTrack(
  uri: 'file://$folder/song.flac',
  filePath: '$folder/song.flac',
  title: 'Song',
  artist: 'Nova',
  album: 'Night',
  albumArtist: 'Nova',
  genre: 'Ambient',
  durationMs: 60000,
  trackNumber: 1,
  discNumber: 1,
  year: 2024,
  dateAddedMs: 1,
  dateModifiedMs: 1,
  sizeBytes: 10,
  folderPath: folder,
  artworkBytes: embedded,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('groovy/media');
  late Directory temp;

  setUp(() async {
    temp = await Directory.systemTemp.createTemp('groovy_art_');
  });

  tearDown(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
    await temp.delete(recursive: true);
  });

  test('reads sample rate and bitrate from Android MediaStore', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          if (call.method != 'queryAudio') return null;
          return [
            <String, Object?>{
              'uri': 'content://media/external/audio/media/7',
              'filePath': '/sdcard/Music/track.flac',
              'title': 'Track',
              'artist': 'Nova',
              'album': 'Night',
              'albumArtist': 'Nova',
              'genre': 'Ambient',
              'durationMs': 60000,
              'trackNumber': 1,
              'year': 2024,
              'dateAdded': 1,
              'dateModified': 1,
              'sizeBytes': 10,
              'folderPath': 'Music',
              'bitrate': 900000,
              'sampleRate': 44100,
              'format': 'flac',
            },
          ];
        });

    final tracks = await AndroidMediaSource().scan(sinceMs: 0);

    expect(tracks.single.bitrate, 900000);
    expect(tracks.single.sampleRate, 44100);
  });

  test('falls back to conventional folder artwork', () async {
    final cover = File('${temp.path}/cover.jpg')
      ..writeAsBytesSync([1, 2, 3, 4]);
    final source = DirectoryMediaSource([temp]);

    final bytes = await source.artworkFor(trackIn(temp.path));

    expect(bytes, cover.readAsBytesSync());
  });

  test('prefers embedded artwork over folder files', () async {
    File('${temp.path}/cover.jpg').writeAsBytesSync([1, 2, 3]);
    final embedded = Uint8List.fromList([9, 8, 7]);
    final source = DirectoryMediaSource([temp]);

    final bytes = await source.artworkFor(
      trackIn(temp.path, embedded: embedded),
    );

    expect(bytes, embedded);
  });

  test('ignores unrelated images in the folder', () async {
    File('${temp.path}/screenshot.jpg').writeAsBytesSync([1, 2, 3]);
    final source = DirectoryMediaSource([temp]);

    expect(await source.artworkFor(trackIn(temp.path)), isNull);
  });
}
