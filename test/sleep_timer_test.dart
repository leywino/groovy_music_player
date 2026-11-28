import 'package:flutter_test/flutter_test.dart';
import 'package:groovy_music_player/playback/playback_service.dart';

import 'helpers/app_harness.dart';
import 'helpers/fakes.dart';

void main() {
  testWidgets('sleep timer pauses playback when its deadline passes', (
    tester,
  ) async {
    final harness = await TestHarness.create();
    addTearDown(harness.dispose);
    final id = await harness.seedTrack(title: 'Aurora', artist: 'Nova');
    final track = (await harness.services.library.byIds([id])).single;

    var now = DateTime(2026, 3, 1, 22);
    final service = PlaybackService(
      engine: FakeAudioEngine(),
      persistence: MemoryPersistence(),
      trackLoader: harness.services.library.byIds,
      clock: () => now,
    );
    addTearDown(service.dispose);
    service.configure(fadeTransitions: false, replayGain: false);
    await service.init();
    await service.playTrack(track);
    expect(service.playing, isTrue);

    await service.startSleepTimer(const Duration(minutes: 15));
    expect(service.snapshot.value.sleepDeadline, isNotNull);

    now = now.add(const Duration(minutes: 15, seconds: 2));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();

    expect(service.playing, isFalse);
    expect(service.snapshot.value.sleepDeadline, isNull);
  });

  testWidgets('cancelling the sleep timer keeps playback running', (
    tester,
  ) async {
    final harness = await TestHarness.create();
    addTearDown(harness.dispose);
    final id = await harness.seedTrack(title: 'Aurora', artist: 'Nova');
    final track = (await harness.services.library.byIds([id])).single;

    var now = DateTime(2026, 3, 1, 22);
    final service = PlaybackService(
      engine: FakeAudioEngine(),
      persistence: MemoryPersistence(),
      trackLoader: harness.services.library.byIds,
      clock: () => now,
    );
    addTearDown(service.dispose);
    await service.init();
    await service.playTrack(track);

    await service.startSleepTimer(const Duration(minutes: 1));
    service.cancelSleepTimer();
    now = now.add(const Duration(minutes: 5));
    await tester.pump(const Duration(seconds: 2));

    expect(service.playing, isTrue);
    expect(service.snapshot.value.sleepDeadline, isNull);
  });
}
