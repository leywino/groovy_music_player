import 'dart:async';
import 'dart:math' as math;

import 'package:just_audio/just_audio.dart';

import '../domain/models.dart';

/// Small seam over just_audio so queue behaviour can be unit tested without
/// platform channels.
abstract interface class AudioEngine {
  Stream<int> get indexStream;
  Stream<Duration> get positionStream;
  Stream<Duration?> get durationStream;
  Stream<bool> get playingStream;
  Stream<ProcessingState> get processingStream;
  Stream<Object> get errorStream;
  Stream<int?> get androidSessionIdStream;
  Duration get position;
  Duration? get duration;
  int get currentIndex;
  bool get playing;
  int? get androidSessionId;

  Future<void> load(
    List<String> uris, {
    int initialIndex = 0,
    Duration initialPosition = Duration.zero,
  });
  Future<void> play();
  Future<void> pause();
  Future<void> seekTo(Duration position);
  Future<void> seekToIndex(int index, {Duration position});
  Future<void> setVolume(double volume);
  Future<void> setSpeed(double speed);
  Future<void> stop();
  Future<void> dispose();
}

class JustAudioEngine implements AudioEngine {
  JustAudioEngine() : _player = AudioPlayer() {
    _player.setAutomaticallyWaitsToMinimizeStalling(true);
  }

  final AudioPlayer _player;
  final _error = StreamController<Object>.broadcast();

  @override
  Stream<int> get indexStream =>
      _player.currentIndexStream.where((index) => index != null).cast<int>();
  @override
  Stream<Duration> get positionStream => _player.positionStream;
  @override
  Stream<Duration?> get durationStream => _player.durationStream;
  @override
  Stream<bool> get playingStream => _player.playingStream;
  @override
  Stream<ProcessingState> get processingStream => _player.processingStateStream;
  @override
  Stream<Object> get errorStream => _error.stream;
  @override
  Stream<int?> get androidSessionIdStream =>
      _player.androidAudioSessionIdStream;
  @override
  Duration get position => _player.position;
  @override
  Duration? get duration => _player.duration;
  @override
  int get currentIndex => _player.currentIndex ?? 0;
  @override
  bool get playing => _player.playing;
  @override
  @override
  int? get androidSessionId => _player.androidAudioSessionId;

  @override
  Future<void> load(
    List<String> uris, {
    int initialIndex = 0,
    Duration initialPosition = Duration.zero,
  }) async {
    final sources = [
      for (final uri in uris) AudioSource.uri(Uri.parse(uri), tag: uri),
    ];
    try {
      await _player.setAudioSources(
        sources,
        initialIndex: initialIndex.clamp(0, math.max(0, uris.length - 1)),
        initialPosition: initialPosition,
        preload: true,
      );
    } catch (error) {
      _error.add(error);
      rethrow;
    }
  }

  @override
  Future<void> play() => _player.play();
  @override
  Future<void> pause() => _player.pause();
  @override
  Future<void> seekTo(Duration position) => _player.seek(position);
  @override
  Future<void> seekToIndex(int index, {Duration position = Duration.zero}) =>
      _player.seek(position, index: index);
  @override
  Future<void> setVolume(double volume) =>
      _player.setVolume(volume.clamp(0, 1));
  @override
  Future<void> setSpeed(double speed) => _player.setSpeed(speed);
  @override
  Future<void> stop() async {
    await _player.stop();
  }

  @override
  Future<void> dispose() async {
    await _error.close();
    await _player.dispose();
  }
}

/// Persisted queue snapshot. Kept platform-agnostic for testability.
abstract interface class PlaybackPersistence {
  Future<Map<String, dynamic>?> read();
  Future<void> write(Map<String, dynamic> state);
  Future<void> clear();
}

abstract interface class PlaybackHistory {
  Future<int> recordStart(int trackId);
  Future<void> updateProgress(int historyId, int msPlayed);
  Future<void> finish(
    int historyId, {
    required int msPlayed,
    required bool completed,
    required bool skipped,
    int? trackId,
  });
}

class PlaybackSnapshot {
  const PlaybackSnapshot({
    this.current,
    this.playing = false,
    this.buffering = false,
    this.position = Duration.zero,
    this.duration = Duration.zero,
    this.shuffle = false,
    this.repeat = PlaybackRepeatMode.off,
    this.speed = 1,
    this.hasQueue = false,
    this.queueLength = 0,
    this.index = 0,
    this.sleepDeadline,
    this.error,
  });

  final Track? current;
  final bool playing;
  final bool buffering;
  final Duration position;
  final Duration duration;
  final bool shuffle;
  final PlaybackRepeatMode repeat;
  final double speed;
  final bool hasQueue;
  final int queueLength;
  final int index;
  final DateTime? sleepDeadline;
  final String? error;

  double get progress {
    final total = duration.inMilliseconds;
    if (total <= 0) return 0;
    return (position.inMilliseconds / total).clamp(0, 1);
  }

  PlaybackSnapshot copyWith({
    Track? current,
    bool? playing,
    bool? buffering,
    Duration? position,
    Duration? duration,
    bool? shuffle,
    PlaybackRepeatMode? repeat,
    double? speed,
    bool? hasQueue,
    int? queueLength,
    int? index,
    DateTime? sleepDeadline,
    String? error,
    bool clearError = false,
  }) => PlaybackSnapshot(
    current: current ?? this.current,
    playing: playing ?? this.playing,
    buffering: buffering ?? this.buffering,
    position: position ?? this.position,
    duration: duration ?? this.duration,
    shuffle: shuffle ?? this.shuffle,
    repeat: repeat ?? this.repeat,
    speed: speed ?? this.speed,
    hasQueue: hasQueue ?? this.hasQueue,
    queueLength: queueLength ?? this.queueLength,
    index: index ?? this.index,
    sleepDeadline: sleepDeadline ?? this.sleepDeadline,
    error: clearError ? null : (error ?? this.error),
  );
}
