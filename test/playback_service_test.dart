import 'package:flutter_test/flutter_test.dart';
import 'package:groovy_music_player/domain/models.dart';
import 'package:groovy_music_player/playback/playback_service.dart';

import 'helpers/fakes.dart';

void main() {
  late FakeAudioEngine engine;
  late MemoryPersistence persistence;
  late FakeHistory history;
  late PlaybackService service;

  setUp(() async {
    engine = FakeAudioEngine();
    persistence = MemoryPersistence();
    history = FakeHistory();
    service = PlaybackService(
      engine: engine,
      persistence: persistence,
      history: history,
      trackLoader: (ids) async => [for (final id in ids) testTrack(id)],
    )..configure(fadeTransitions: false, replayGain: false);
    await service.init();
  });

  tearDown(() async {
    await service.dispose();
  });

  test('setting a queue loads tracks in order and starts playback', () async {
    final tracks = [testTrack(1), testTrack(2), testTrack(3)];
    await service.setQueue(tracks, startIndex: 1);

    expect(engine.loaded, tracks.map((t) => t.path).toList());
    expect(engine.lastInitialIndex, 1);
    expect(engine.playing, isTrue);
    expect(service.current?.id, 2);
    expect(service.snapshot.value.queueLength, 3);
    expect(service.snapshot.value.playing, isTrue);
    expect(persistence.state?['ids'], [1, 2, 3]);
  });

  test('next advances and repeat all wraps around', () async {
    await service.setQueue([
      testTrack(1),
      testTrack(2),
      testTrack(3),
    ], autoPlay: false);

    await service.next();
    expect(service.current?.id, 2);
    await service.next();
    expect(service.current?.id, 3);
    await service.next();
    expect(service.current?.id, 3);
    expect(engine.playing, isFalse);

    await service.setRepeat(PlaybackRepeatMode.all);
    await service.next();
    expect(service.current?.id, 1);
  });

  test('previous restarts the track after three seconds', () async {
    await service.setQueue([testTrack(1), testTrack(2)], startIndex: 1);

    engine.position = const Duration(seconds: 10);
    await service.previous();
    expect(service.current?.id, 2);
    expect(engine.position, Duration.zero);

    await service.previous();
    expect(service.current?.id, 1);
  });

  test('repeat one replays the current track on completion', () async {
    await service.setQueue([testTrack(1), testTrack(2)]);
    await service.setRepeat(PlaybackRepeatMode.one);
    final starts = history.records.length;

    engine.complete();
    await Future<void>.delayed(Duration.zero);

    expect(service.current?.id, 1);
    expect(history.records.length, greaterThan(starts));
    expect(engine.playing, isTrue);
    expect(history.records.first.completed, isTrue);
  });

  test('repeat off stops at the end of the queue', () async {
    await service.setQueue([testTrack(1)]);
    engine.complete();
    await Future<void>.delayed(Duration.zero);

    expect(service.current?.id, 1);
    expect(engine.playing, isFalse);
    expect(history.records.single.completed, isTrue);
  });

  test(
    'removing the playing track continues from the next track start',
    () async {
      await service.setQueue([testTrack(1), testTrack(2), testTrack(3)]);
      engine.position = const Duration(seconds: 45);

      await service.removeFromQueue(0);

      expect(service.current?.id, 2);
      expect(engine.lastInitialPosition, Duration.zero);
      expect(engine.position, Duration.zero);
    },
  );

  test('removing the last queue entry clears persisted state', () async {
    await service.setQueue([testTrack(1)]);
    expect(persistence.state, isNotNull);

    await service.removeFromQueue(0);

    expect(service.queue, isEmpty);
    expect(service.current, isNull);
    expect(service.snapshot.value.queueLength, 0);
    expect(persistence.state, isNull);
  });

  test('queue mutations keep the playing track stable', () async {
    await service.setQueue([
      testTrack(1),
      testTrack(2),
      testTrack(3),
    ], startIndex: 1);

    await service.addNext(testTrack(4));
    expect(service.queue.map((t) => t.id), [1, 2, 4, 3]);

    await service.addToQueue(testTrack(5));
    expect(service.queue.map((t) => t.id), [1, 2, 4, 3, 5]);

    await service.removeFromQueue(0);
    expect(service.current?.id, 2);
    await service.moveQueueItem(3, 0);
    expect(service.current?.id, 2);
    expect(service.queue.last.id, 3);
    expect(engine.loadCount, greaterThan(2));
  });

  test(
    'shuffle preserves the current track and restores source order',
    () async {
      await service.setQueue(
        [testTrack(1), testTrack(2), testTrack(3), testTrack(4)],
        startIndex: 2,
        autoPlay: false,
      );
      await service.toggleShuffle();

      expect(service.shuffle, isTrue);
      expect(service.current?.id, 3);
      expect(service.queue.first.id, 3);
      expect(service.queue.length, 4);

      await service.toggleShuffle();
      expect(service.shuffle, isFalse);
      expect(service.queue.map((t) => t.id), [1, 2, 3, 4]);
      expect(service.current?.id, 3);
    },
  );

  test('history records playback progress and skips', () async {
    await service.setQueue([testTrack(1), testTrack(2)]);
    await service.pause();
    expect(history.records.single.trackId, 1);
    expect(history.records.single.progress, isNotEmpty);

    await service.next();
    expect(history.records.first.skipped, isTrue);
  });

  test('restore rebuilds a persisted queue and position', () async {
    persistence.state = {
      'ids': [11, 12, 13],
      'original': [11, 12, 13],
      'index': 2,
      'currentId': 13,
      'positionMs': 42000,
      'shuffle': false,
      'repeat': 'all',
      'speed': 1.0,
    };

    await service.restore();

    expect(service.queue.map((t) => t.id), [11, 12, 13]);
    expect(service.current?.id, 13);
    expect(service.repeat, PlaybackRepeatMode.all);
    expect(engine.lastInitialPosition, const Duration(milliseconds: 42000));
    expect(engine.lastInitialIndex, 2);
  });

  test('setting speed before restore keeps the saved queue', () async {
    persistence.state = {
      'ids': [11, 12],
      'original': [11, 12],
      'index': 1,
      'currentId': 12,
      'positionMs': 9000,
      'shuffle': false,
      'repeat': 'off',
      'speed': 1.0,
    };

    await service.setSpeed(1.5);

    expect(persistence.state, isNotNull);
    await service.restore();
    expect(service.queue.map((t) => t.id), [11, 12]);
    expect(service.current?.id, 12);
  });

  test('manual next records the new track in history', () async {
    await service.setQueue([testTrack(1), testTrack(2)]);
    expect(history.records, hasLength(1));

    await service.next();

    expect(service.current?.id, 2);
    expect(history.records, hasLength(2));
    expect(history.records.last.trackId, 2);
    expect(history.records.first.skipped, isTrue);
  });

  test('natural track advance marks the previous track completed', () async {
    await service.setQueue([testTrack(1), testTrack(2)]);
    engine.emitPosition(const Duration(minutes: 2, seconds: 59));

    engine.seekToIndex(1);
    await Future<void>.delayed(Duration.zero);

    expect(history.records.first.completed, isTrue);
    expect(history.records.first.skipped, isFalse);
    expect(service.current?.id, 2);
  });

  test('progress writes are throttled to five-second intervals', () async {
    await service.setQueue([testTrack(1)]);
    expect(history.records.single.progress, isEmpty);

    for (var i = 0; i < 10; i++) {
      engine.emitPosition(Duration(milliseconds: 5000 + i * 100));
    }
    await Future<void>.delayed(Duration.zero);
    expect(history.records.single.progress, hasLength(1));

    engine.emitPosition(const Duration(seconds: 6));
    await Future<void>.delayed(Duration.zero);
    expect(history.records.single.progress, hasLength(1));

    engine.emitPosition(const Duration(seconds: 10));
    await Future<void>.delayed(Duration.zero);
    expect(history.records.single.progress, hasLength(2));
  });

  test('play after the queue ends restarts from the beginning', () async {
    await service.setQueue([testTrack(1)], autoPlay: false);
    engine.position = const Duration(minutes: 3);
    await service.play();
    await service.setRepeat(PlaybackRepeatMode.off);
    engine.complete();
    await Future<void>.delayed(Duration.zero);

    expect(engine.playing, isFalse);
    await service.play();

    expect(engine.playing, isTrue);
    expect(engine.position, Duration.zero);
  });

  test('empty queue ignores play and next', () async {
    await service.play();
    await service.next();
    expect(engine.playing, isFalse);
    expect(service.current, isNull);
  });
}
