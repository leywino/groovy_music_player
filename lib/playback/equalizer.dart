import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class EqBand {
  const EqBand(this.index, this.centerFrequency, this.minLevel, this.maxLevel);
  final int index;
  final int centerFrequency;
  final int minLevel;
  final int maxLevel;
}

class EqPreset {
  const EqPreset(this.index, this.name);
  final int index;
  final String name;
}

class EqualizerState {
  const EqualizerState({
    this.available = false,
    this.bands = const [],
    this.presets = const [],
    this.enabled = false,
    this.bandLevels = const {},
    this.bassBoostAvailable = false,
    this.bassBoost = 0,
    this.virtualizerAvailable = false,
    this.virtualizer = 0,
    this.selectedPreset,
    this.error,
  });

  final bool available;
  final List<EqBand> bands;
  final List<EqPreset> presets;
  final bool enabled;
  final Map<int, int> bandLevels;
  final bool bassBoostAvailable;
  final int bassBoost;
  final bool virtualizerAvailable;
  final int virtualizer;
  final int? selectedPreset;
  final String? error;

  EqualizerState copyWith({
    bool? available,
    List<EqBand>? bands,
    List<EqPreset>? presets,
    bool? enabled,
    Map<int, int>? bandLevels,
    bool? bassBoostAvailable,
    int? bassBoost,
    bool? virtualizerAvailable,
    int? virtualizer,
    int? selectedPreset,
    String? error,
  }) => EqualizerState(
    available: available ?? this.available,
    bands: bands ?? this.bands,
    presets: presets ?? this.presets,
    enabled: enabled ?? this.enabled,
    bandLevels: bandLevels ?? this.bandLevels,
    bassBoostAvailable: bassBoostAvailable ?? this.bassBoostAvailable,
    bassBoost: bassBoost ?? this.bassBoost,
    virtualizerAvailable: virtualizerAvailable ?? this.virtualizerAvailable,
    virtualizer: virtualizer ?? this.virtualizer,
    selectedPreset: selectedPreset ?? this.selectedPreset,
    error: error ?? this.error,
  );
}

/// Android exposes AudioEffect.Equalizer for the ExoPlayer audio session.
/// iOS does not offer a system equalizer for AVPlayer playback; the state
/// reports `available: false` so the UI can explain the limitation honestly.
class EqualizerController {
  EqualizerController({bool? androidOverride})
    : _supported = androidOverride ?? (!kIsWeb && Platform.isAndroid);

  static const _channel = MethodChannel('groovy/audio_effects');
  final bool _supported;
  final ValueNotifier<EqualizerState> state = ValueNotifier(
    const EqualizerState(),
  );
  int? _sessionId;
  EqualizerState? _pending;

  bool get supported => _supported;

  Future<void> attachSession(int sessionId) async {
    if (!_supported || sessionId == 0) return;
    if (_sessionId == sessionId && state.value.available) return;
    _sessionId = sessionId;
    try {
      final data = await _channel.invokeMapMethod<String, dynamic>('attach', {
        'sessionId': sessionId,
      });
      if (data == null) {
        state.value = state.value.copyWith(available: false);
        return;
      }
      final bands = (data['bands'] as List).map((raw) {
        final map = (raw as Map).cast<String, dynamic>();
        return EqBand(
          (map['index'] as num).toInt(),
          (map['centerFrequency'] as num).toInt(),
          (map['minLevel'] as num).toInt(),
          (map['maxLevel'] as num).toInt(),
        );
      }).toList();
      final presets = (data['presets'] as List).map((raw) {
        final map = (raw as Map).cast<String, dynamic>();
        return EqPreset((map['index'] as num).toInt(), map['name'] as String);
      }).toList();
      final levels = _levelsFrom(data);
      state.value = EqualizerState(
        available: true,
        bands: bands,
        presets: presets,
        enabled: _pending?.enabled ?? false,
        bandLevels: levels ?? {for (final b in bands) b.index: 0},
        bassBoostAvailable: data['bassBoostAvailable'] as bool? ?? false,
        bassBoost: _pending?.bassBoost ?? 0,
        virtualizerAvailable: data['virtualizerAvailable'] as bool? ?? false,
        virtualizer: _pending?.virtualizer ?? 0,
        selectedPreset: _pending?.selectedPreset,
      );
      final pending = _pending;
      _pending = null;
      if (pending != null && pending.enabled) {
        await setEnabled(true);
        for (final entry in pending.bandLevels.entries) {
          await setBandLevel(entry.key, entry.value);
        }
        if (pending.bassBoost > 0) await setBassBoost(pending.bassBoost);
        if (pending.virtualizer > 0) await setVirtualizer(pending.virtualizer);
      }
    } on PlatformException catch (e) {
      state.value = state.value.copyWith(available: false, error: e.message);
    }
  }

  Future<void> setEnabled(bool enabled) async {
    if (!_supported) return;
    if (!state.value.available) {
      _pending = state.value.copyWith(enabled: enabled);
      state.value = state.value.copyWith(enabled: enabled);
      return;
    }
    state.value = state.value.copyWith(enabled: enabled);
    await _channel.invokeMethod('setEnabled', {'enabled': enabled});
  }

  Future<void> setBandLevel(int band, int level) async {
    if (!_supported) return;
    final levels = {...state.value.bandLevels, band: level};
    state.value = state.value.copyWith(bandLevels: levels, selectedPreset: -1);
    if (state.value.available) {
      await _channel.invokeMethod('setBandLevel', {
        'band': band,
        'level': level,
      });
    }
  }

  Future<void> applyPreset(int preset) async {
    if (!_supported) return;
    state.value = state.value.copyWith(selectedPreset: preset);
    if (!state.value.available) return;
    try {
      final data = await _channel.invokeMapMethod<String, dynamic>(
        'usePreset',
        {'preset': preset},
      );
      final levels = _levelsFrom(data);
      if (levels != null) {
        state.value = state.value.copyWith(
          bandLevels: levels,
          selectedPreset: preset,
        );
      }
    } on PlatformException catch (e) {
      state.value = state.value.copyWith(selectedPreset: -1, error: e.message);
    }
  }

  Map<int, int>? _levelsFrom(Map<String, dynamic>? data) {
    final raw = data?['bandLevels'];
    if (raw is! List) return null;
    return {for (var i = 0; i < raw.length; i++) i: (raw[i] as num).toInt()};
  }

  Future<void> setBassBoost(int strength) async {
    if (!_supported) return;
    state.value = state.value.copyWith(bassBoost: strength);
    if (state.value.available) {
      await _channel.invokeMethod('setBassBoost', {'strength': strength});
    }
  }

  Future<void> setVirtualizer(int strength) async {
    if (!_supported) return;
    state.value = state.value.copyWith(virtualizer: strength);
    if (state.value.available) {
      await _channel.invokeMethod('setVirtualizer', {'strength': strength});
    }
  }

  Future<void> reset() async {
    final levels = {for (final band in state.value.bands) band.index: 0};
    state.value = state.value.copyWith(bandLevels: levels, selectedPreset: -1);
    for (final entry in levels.entries) {
      await setBandLevel(entry.key, entry.value);
    }
  }

  Future<void> release() async {
    if (!_supported) return;
    try {
      await _channel.invokeMethod('release');
    } on PlatformException {
      // Audio session may already be gone.
    }
    _sessionId = null;
    state.value = const EqualizerState();
  }
}
