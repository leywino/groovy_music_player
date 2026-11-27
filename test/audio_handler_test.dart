import 'package:audio_service/audio_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:groovy_music_player/playback/audio_handler.dart';
import 'package:groovy_music_player/playback/playback_service.dart';

import 'helpers/fakes.dart';

void main() {
  test('clearing the queue resets the media session', () async {
    final service = PlaybackService(
      engine: FakeAudioEngine(),
      persistence: MemoryPersistence(),
      history: FakeHistory(),
      trackLoader: (ids) async => [for (final id in ids) testTrack(id)],
    )..configure(fadeTransitions: false, replayGain: false);
    final handler = GroovyAudioHandler(service, (_) => null);

    await service.setQueue([testTrack(1), testTrack(2)], autoPlay: false);
    expect(handler.mediaItem.value?.id, '1');
    expect(handler.queue.value, hasLength(2));

    await service.clearQueue();

    expect(handler.mediaItem.value, isNull);
    expect(handler.queue.value, isEmpty);
    expect(
      handler.playbackState.value.processingState,
      AudioProcessingState.idle,
    );
    await service.dispose();
  });

  test('media session follows track changes', () async {
    final service = PlaybackService(
      engine: FakeAudioEngine(),
      persistence: MemoryPersistence(),
      history: FakeHistory(),
      trackLoader: (ids) async => [for (final id in ids) testTrack(id)],
    )..configure(fadeTransitions: false, replayGain: false);
    final handler = GroovyAudioHandler(service, (_) => null);

    await service.setQueue([testTrack(1), testTrack(2)], autoPlay: false);
    await service.next();

    expect(handler.mediaItem.value?.id, '2');
    expect(
      handler.playbackState.value.processingState,
      AudioProcessingState.ready,
    );
    await service.dispose();
  });
}
