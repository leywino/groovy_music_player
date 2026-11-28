import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:groovy_music_player/playback/equalizer.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('groovy/audio_effects');

  Map<String, Object?> attachPayload({List<int> levels = const [0, 0]}) => {
    'available': true,
    'bands': [
      {'index': 0, 'centerFrequency': 60, 'minLevel': -1500, 'maxLevel': 1500},
      {'index': 1, 'centerFrequency': 910, 'minLevel': -1500, 'maxLevel': 1500},
    ],
    'presets': [
      {'index': 0, 'name': 'Normal'},
      {'index': 1, 'name': 'Rock'},
    ],
    'bandLevels': levels,
    'bassBoostAvailable': false,
    'virtualizerAvailable': true,
  };

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  test('preset levels come from the device effect', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          if (call.method == 'attach') return attachPayload();
          if (call.method == 'usePreset') {
            return attachPayload(levels: [400, -300]);
          }
          return true;
        });

    final controller = EqualizerController(androidOverride: true);
    await controller.attachSession(42);

    expect(controller.state.value.available, isTrue);
    expect(controller.state.value.bands, hasLength(2));

    await controller.applyPreset(1);

    expect(controller.state.value.selectedPreset, 1);
    expect(controller.state.value.bandLevels, {0: 400, 1: -300});
  });

  test('editing a band clears the selected preset', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          if (call.method == 'attach') return attachPayload();
          if (call.method == 'usePreset') {
            return attachPayload(levels: [400, -300]);
          }
          return true;
        });

    final controller = EqualizerController(androidOverride: true);
    await controller.attachSession(42);
    await controller.applyPreset(1);

    await controller.setBandLevel(0, 100);

    expect(controller.state.value.selectedPreset, -1);
    expect(controller.state.value.bandLevels, {0: 100, 1: -300});
  });
}
