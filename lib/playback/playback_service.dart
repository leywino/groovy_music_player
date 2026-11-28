import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';

import '../domain/models.dart';
import 'audio_engine.dart';

class PlaybackService {
  PlaybackService({
    required this._engine,
    required this._persistence,
    this._history,
    this._trackLoader,
    DateTime Function()? clock,
  }) : _now = clock ?? DateTime.now;

  final AudioEngine _engine;
  final PlaybackPersistence _persistence;
  final PlaybackHistory? _history;
  final Future<List<Track>> Function(List<int> ids)? _trackLoader;
  final DateTime Function() _now;

  final ValueNotifier<PlaybackSnapshot> snapshot = ValueNotifier(
    const PlaybackSnapshot(),
  );

  List<Track> _queue = [];
  List<int> _originalOrder = [];
  int _index = 0;
  bool _shuffle = false;
  PlaybackRepeatMode _repeat = PlaybackRepeatMode.off;
  double _speed = 1;
  double _baseVolume = 1;
  bool _fade = true;
  bool _replayGain = false;
  bool _handlingCompletion = false;
  double _fadeFactor = 1;
  Timer? _fadeTimer;
  Timer? _sleepTimer;
  Timer? _persistTimer;
  DateTime? _sleepDeadline;

  int? _historyId;
  int? _historyTrackId;
  bool _startingHistory = false;
  Duration _lastPosition = Duration.zero;
  int _lastProgressSecond = -1;
  bool _atEnd = false;

  final List<StreamSubscription<dynamic>> _subscriptions = [];

  Stream<int?> get sessionIdStream => _engine.androidSessionIdStream;

  List<Track> get queue => List.unmodifiable(_queue);
  int get index => _index;
  Track? get current =>
      _index >= 0 && _index < _queue.length ? _queue[_index] : null;
  bool get playing => _engine.playing;
  bool get shuffle => _shuffle;
  PlaybackRepeatMode get repeat => _repeat;

  Future<void> init() async {
    _subscriptions.addAll([
      _engine.indexStream.listen(_onIndexChanged),
      _engine.positionStream.listen(_onPosition),
      _engine.durationStream.listen(_onDuration),
      _engine.playingStream.listen(_onPlaying),
      _engine.processingStream.listen(_onProcessing),
      _engine.errorStream.listen(_onError),
    ]);
    _emit();
  }

  Future<void> restore() async {
    final state = await _persistence.read();
    if (state == null) return;
    final ids = (state['ids'] as List?)?.map((e) => '$e').toList() ?? [];
    final trackIds = ids.map(int.tryParse).whereType<int>().toList();
    if (trackIds.isEmpty || _trackLoader == null) return;
    final tracks = await _trackLoader(trackIds);
    if (tracks.isEmpty) return;
    _shuffle = state['shuffle'] as bool? ?? false;
    _repeat = PlaybackRepeatMode.values.firstWhere(
      (r) => r.name == state['repeat'],
      orElse: () => PlaybackRepeatMode.off,
    );
    _speed = (state['speed'] as num?)?.toDouble() ?? 1;
    _atEnd = false;
    _queue = tracks;
    final originalIds =
        (state['original'] as List?)?.map((e) => '$e').toList() ?? ids;
    _originalOrder = originalIds.map(int.tryParse).whereType<int>().toList();
    if (_originalOrder.length != _queue.length) {
      _originalOrder = _queue.map((t) => t.id).toList();
    }
    final storedIndex = (state['index'] as num?)?.toInt() ?? 0;
    final currentId = state['currentId'] as int?;
    final found = currentId == null
        ? -1
        : _queue.indexWhere((t) => t.id == currentId);
    _index = found >= 0 ? found : storedIndex.clamp(0, _queue.length - 1);
    final position = Duration(
      milliseconds: (state['positionMs'] as num?)?.toInt() ?? 0,
    );
    try {
      await _engine.load(
        _queue.map((t) => t.path).toList(),
        initialIndex: _index,
        initialPosition: position,
      );
      await _engine.setSpeed(_speed);
    } catch (_) {
      // A stale queue entry can fail to load; drop restoration gracefully.
      await _persistence.clear();
      _queue = [];
      _index = 0;
      _emit();
      return;
    } finally {
      // Restoration failures are handled above.
    }
    _emit();
    await _applyVolume();
  }

  Future<void> setQueue(
    List<Track> tracks, {
    int startIndex = 0,
    Duration initialPosition = Duration.zero,
    bool autoPlay = true,
  }) async {
    if (tracks.isEmpty) return;
    await _closeHistory(completed: false, skipped: false);
    final start = startIndex.clamp(0, tracks.length - 1);
    final currentTrack = tracks[start];
    // Keep the current track first when shuffle is requested at queue start.
    _queue = _shuffle ? _shuffledWithFirst(tracks, currentTrack) : [...tracks];
    _originalOrder = tracks.map((t) => t.id).toList();
    _index = _queue
        .indexWhere((t) => t.id == currentTrack.id)
        .clamp(0, _queue.length);
    _historyId = null;
    _historyTrackId = null;
    _lastPosition = initialPosition;
    _lastProgressSecond = -1;
    _atEnd = false;
    try {
      await _engine.load(
        _queue.map((t) => t.path).toList(),
        initialIndex: _index,
        initialPosition: initialPosition,
      );
      await _engine.setSpeed(_speed);
      if (autoPlay) {
        await play();
      } else {
        _emit();
      }
    } catch (e) {
      _onError(e);
    }
    await _persist(force: true);
  }

  Future<void> playTrack(
    Track track, {
    List<Track>? context,
    int startIndex = 0,
  }) async {
    if (context != null && context.isNotEmpty) {
      await setQueue(context, startIndex: startIndex);
    } else {
      await setQueue([track]);
    }
  }

  Future<void> play() async {
    if (_queue.isEmpty) return;
    if (_atEnd) {
      _atEnd = false;
      await _engine.seekTo(Duration.zero);
    }
    await _ensureHistory();
    _fadeFactor = _fade ? 0 : 1;
    await _applyVolume();
    await _engine.play();
    if (_fade) _fadeTo(1, 600);
    _emit();
  }

  Future<void> pause() async {
    if (_fade && _engine.playing) {
      _fadeTo(0, 220);
      await Future<void>.delayed(const Duration(milliseconds: 230));
    }
    await _engine.pause();
    _fadeFactor = 1;
    _emit();
    await _saveProgress();
  }

  Future<void> toggle() async {
    if (_engine.playing) {
      await pause();
    } else {
      await play();
    }
  }

  Future<void> seek(Duration position) async {
    _atEnd = false;
    _lastPosition = position;
    await _engine.seekTo(position);
    _emit();
  }

  Future<void> seekToIndex(int index) async {
    if (index < 0 || index >= _queue.length) return;
    _atEnd = false;
    await _engine.seekToIndex(index);
    if (!_engine.playing) await _engine.play();
    if (_engine.playing) await _ensureHistory();
    _emit();
  }

  Future<void> next() async {
    if (_queue.isEmpty) return;
    await _closeHistory(
      completed: false,
      skipped: _lastPosition < (current?.duration ?? Duration.zero) ~/ 2,
    );
    _atEnd = false;
    if (_index < _queue.length - 1) {
      _index++;
      await _engine.seekToIndex(_index);
      _emit();
      if (!_engine.playing) await _engine.play();
      if (_engine.playing) await _ensureHistory();
    } else if (_repeat == PlaybackRepeatMode.all) {
      _index = 0;
      await _engine.seekToIndex(0);
      _emit();
      if (!_engine.playing) await _engine.play();
      if (_engine.playing) await _ensureHistory();
    } else {
      _atEnd = true;
      await _engine.pause();
      _emit();
      await _persist(force: true);
    }
  }

  Future<void> previous() async {
    if (_queue.isEmpty) return;
    if (_engine.position > const Duration(seconds: 3)) {
      await seek(Duration.zero);
      return;
    }
    await _closeHistory(completed: false, skipped: true);
    _atEnd = false;
    if (_index > 0) {
      _index--;
    } else if (_repeat == PlaybackRepeatMode.all) {
      _index = _queue.length - 1;
    }
    await _engine.seekToIndex(_index);
    _emit();
    if (!_engine.playing) await _engine.play();
    if (_engine.playing) await _ensureHistory();
  }

  Future<void> toggleShuffle() async {
    final track = current;
    if (track == null) return;
    final position = _engine.position;
    _shuffle = !_shuffle;
    if (_shuffle) {
      _queue = _shuffledWithFirst(_queue, track);
    } else {
      final byId = {for (final t in _queue) t.id: t};
      final restored = <Track>[
        for (final id in _originalOrder)
          if (byId[id] != null) byId[id]!,
        for (final t in _queue)
          if (!_originalOrder.contains(t.id)) t,
      ];
      _queue = restored;
    }
    _index = _queue
        .indexWhere((t) => t.id == track.id)
        .clamp(0, _queue.length - 1);
    try {
      await _engine.load(
        _queue.map((t) => t.path).toList(),
        initialIndex: _index,
        initialPosition: position,
      );
      if (_engine.playing) await _engine.play();
    } catch (e) {
      _onError(e);
    }
    _emit();
    await _persist(force: true);
  }

  Future<void> setRepeat(PlaybackRepeatMode mode) async {
    _repeat = mode;
    _emit();
    await _persist(force: true);
  }

  Future<void> cycleRepeat() async {
    await setRepeat(switch (_repeat) {
      PlaybackRepeatMode.off => PlaybackRepeatMode.all,
      PlaybackRepeatMode.all => PlaybackRepeatMode.one,
      PlaybackRepeatMode.one => PlaybackRepeatMode.off,
    });
  }

  Future<void> addNext(Track track) async {
    if (_queue.isEmpty) return setQueue([track]);
    _queue.insert(_index + 1, track);
    if (!_originalOrder.contains(track.id)) _originalOrder.add(track.id);
    await _rebuildKeepingPosition();
  }

  Future<void> addToQueue(Track track) async {
    if (_queue.isEmpty) return setQueue([track], autoPlay: true);
    _queue.add(track);
    if (!_originalOrder.contains(track.id)) _originalOrder.add(track.id);
    await _rebuildKeepingPosition();
  }

  Future<void> addManyToQueue(List<Track> tracks) async {
    if (tracks.isEmpty) return;
    if (_queue.isEmpty) return setQueue(tracks);
    for (final track in tracks) {
      _queue.add(track);
      if (!_originalOrder.contains(track.id)) _originalOrder.add(track.id);
    }
    await _rebuildKeepingPosition();
  }

  Future<void> removeFromQueue(int index) async {
    if (index < 0 || index >= _queue.length) return;
    final removingCurrent = index == _index;
    _queue.removeAt(index);
    _originalOrder.removeWhere((id) => !_queue.any((t) => t.id == id));
    if (_queue.isEmpty) {
      await _closeHistory(completed: false, skipped: true);
      await _engine.stop();
      _index = -1;
      _emit();
      await _persist(force: true);
      return;
    }
    if (index < _index) _index--;
    if (removingCurrent) {
      await _closeHistory(completed: false, skipped: true);
      _index = _index.clamp(0, _queue.length - 1);
      await _rebuildKeepingPosition(position: Duration.zero);
      return;
    }
    await _rebuildKeepingPosition();
  }

  Future<void> moveQueueItem(int oldIndex, int newIndex) async {
    if (oldIndex == newIndex) return;
    if (oldIndex < 0 || oldIndex >= _queue.length) return;
    final track = current;
    final moving = _queue.removeAt(oldIndex);
    final target = newIndex.clamp(0, _queue.length);
    _queue.insert(target, moving);
    if (track != null) {
      _index = _queue.indexWhere((t) => t.id == track.id);
    }
    await _rebuildKeepingPosition();
  }

  Future<void> clearQueue() async {
    await _closeHistory(completed: false, skipped: false);
    await _engine.stop();
    _queue = [];
    _originalOrder = [];
    _index = -1;
    _historyId = null;
    _historyTrackId = null;
    _emit();
    await _persistence.clear();
  }

  Future<void> setSpeed(double speed) async {
    _speed = speed.clamp(0.5, 2.0);
    await _engine.setSpeed(_speed);
    _emit();
    // Speed can be applied before the queue is restored at startup; persisting
    // an empty queue here would erase the saved session we are about to load.
    if (_queue.isNotEmpty) await _persist(force: true);
  }

  void configure({required bool fadeTransitions, required bool replayGain}) {
    _fade = fadeTransitions;
    _replayGain = replayGain;
    _applyVolume();
  }

  void updateBaseVolume(double volume) {
    _baseVolume = volume.clamp(0, 1);
    _applyVolume();
  }

  Future<void> startSleepTimer(Duration duration) async {
    _sleepTimer?.cancel();
    _sleepDeadline = _now().add(duration);
    _emit();
    _sleepTimer = Timer.periodic(const Duration(seconds: 1), (timer) async {
      final deadline = _sleepDeadline;
      if (deadline == null) return;
      if (_now().isAfter(deadline)) {
        timer.cancel();
        _sleepDeadline = null;
        await pause();
        _emit();
      } else {
        _emit();
      }
    });
  }

  void cancelSleepTimer() {
    _sleepTimer?.cancel();
    _sleepTimer = null;
    _sleepDeadline = null;
    _emit();
  }

  Future<void> _rebuildKeepingPosition({Duration? position}) async {
    final track = current;
    if (track == null) {
      _emit();
      return;
    }
    final target = position ?? _engine.position;
    final wasPlaying = _engine.playing;
    try {
      await _engine.load(
        _queue.map((t) => t.path).toList(),
        initialIndex: _index,
        initialPosition: target,
      );
      if (wasPlaying) await _engine.play();
      if (wasPlaying) await _ensureHistory();
    } catch (e) {
      _onError(e);
    }
    _emit();
    await _persist(force: true);
  }

  void _onIndexChanged(int index) {
    if (index == _index) return;
    final previous = current;
    if (_historyId != null && previous != null) {
      final played = _lastPosition;
      final completed =
          previous.duration > Duration.zero &&
          played >= previous.duration - const Duration(seconds: 1);
      unawaited(
        _history?.finish(
          _historyId!,
          msPlayed: played.inMilliseconds,
          completed: completed,
          skipped: !completed,
          trackId: _historyTrackId,
        ),
      );
      _historyId = null;
      _historyTrackId = null;
    }
    _index = index;
    _atEnd = false;
    _lastPosition = Duration.zero;
    _lastProgressSecond = -1;
    if (_engine.playing) unawaited(_ensureHistory());
    unawaited(_applyVolume());
    _emit();
    unawaited(_persist(force: true));
  }

  void _onPosition(Duration position) {
    _lastPosition = position;
    final snap = snapshot.value;
    snapshot.value = snap.copyWith(position: position);
    if (_engine.playing && position.inSeconds >= _lastProgressSecond + 5) {
      _lastProgressSecond = position.inSeconds;
      unawaited(_saveProgress());
    }
  }

  void _onDuration(Duration? duration) {
    snapshot.value = snapshot.value.copyWith(
      duration: duration ?? Duration.zero,
    );
  }

  void _onPlaying(bool playing) {
    snapshot.value = snapshot.value.copyWith(playing: playing);
    if (playing) unawaited(_ensureHistory());
  }

  void _onProcessing(ProcessingState state) {
    final buffering =
        state == ProcessingState.loading || state == ProcessingState.buffering;
    snapshot.value = snapshot.value.copyWith(buffering: buffering);
    if (state == ProcessingState.completed) {
      unawaited(_onCompleted());
    }
  }

  Future<void> _onCompleted() async {
    if (_handlingCompletion) return;
    _handlingCompletion = true;
    try {
      await _closeHistory(completed: true, skipped: false);
      switch (_repeat) {
        case PlaybackRepeatMode.one:
          _historyTrackId = null;
          await _engine.seekToIndex(_index);
          await _engine.play();
          await _ensureHistory();
        case PlaybackRepeatMode.all:
          _index = 0;
          _historyTrackId = null;
          await _engine.seekToIndex(0);
          await _engine.play();
          await _ensureHistory();
        case PlaybackRepeatMode.off:
          _atEnd = true;
          await _engine.pause();
          _emit();
          await _persist(force: true);
      }
    } finally {
      _handlingCompletion = false;
    }
  }

  void _onError(Object error) {
    snapshot.value = snapshot.value.copyWith(error: error.toString());
  }

  Future<void> _ensureHistory() async {
    final history = _history;
    final track = current;
    if (history == null || track == null || _startingHistory) return;
    if (_historyId != null && _historyTrackId == track.id) return;
    _startingHistory = true;
    try {
      final id = await history.recordStart(track.id);
      _historyId = id;
      _historyTrackId = track.id;
      _lastProgressSecond = _engine.position.inSeconds;
    } finally {
      _startingHistory = false;
    }
  }

  Future<void> _closeHistory({
    required bool completed,
    required bool skipped,
  }) async {
    final history = _history;
    final id = _historyId;
    if (history == null || id == null) return;
    final position = _engine.position;
    _historyId = null;
    await history.finish(
      id,
      msPlayed: position.inMilliseconds,
      completed: completed,
      skipped: skipped,
      trackId: _historyTrackId,
    );
    _historyTrackId = null;
  }

  Future<void> _saveProgress() async {
    final id = _historyId;
    if (id == null) return;
    await _history?.updateProgress(id, _engine.position.inMilliseconds);
    await _persist();
  }

  void _fadeTo(double target, int durationMs) {
    _fadeTimer?.cancel();
    final start = _fadeFactor;
    final steps = math.max(1, durationMs ~/ 40);
    var step = 0;
    _fadeTimer = Timer.periodic(const Duration(milliseconds: 40), (timer) {
      step++;
      final t = (step / steps).clamp(0.0, 1.0);
      _fadeFactor = start + (target - start) * t;
      _applyVolume();
      if (step >= steps) timer.cancel();
    });
  }

  Future<void> _applyVolume() async {
    var gain = 1.0;
    final track = current;
    if (_replayGain && track?.effectiveReplayGain != null) {
      gain = math.pow(10, track!.effectiveReplayGain! / 20).toDouble();
    }
    final value = (_baseVolume * gain * _fadeFactor).clamp(0.0, 1.0);
    await _engine.setVolume(value);
  }

  List<Track> _shuffledWithFirst(List<Track> tracks, Track first) {
    final rest = tracks.where((t) => t.id != first.id).toList()
      ..shuffle(math.Random());
    return [first, ...rest];
  }

  void _emit() {
    final track = current;
    snapshot.value = PlaybackSnapshot(
      current: track,
      playing: _engine.playing,
      buffering: snapshot.value.buffering,
      position: _engine.position,
      duration: _engine.duration ?? track?.duration ?? Duration.zero,
      shuffle: _shuffle,
      repeat: _repeat,
      speed: _speed,
      hasQueue: _queue.isNotEmpty,
      queueLength: _queue.length,
      index: _index,
      sleepDeadline: _sleepDeadline,
      error: snapshot.value.error,
    );
  }

  Future<void> _persist({bool force = false}) async {
    if (_queue.isEmpty) {
      _persistTimer?.cancel();
      _persistTimer = null;
      await _persistence.clear();
      return;
    }
    if (!force) {
      _persistTimer ??= Timer(const Duration(seconds: 3), () {
        _persistTimer = null;
        unawaited(_persist(force: true));
      });
      return;
    }
    _persistTimer?.cancel();
    _persistTimer = null;
    await _persistence.write({
      'ids': _queue.map((t) => t.id).toList(),
      'original': _originalOrder,
      'index': _index,
      'currentId': current?.id,
      'positionMs': _engine.position.inMilliseconds,
      'shuffle': _shuffle,
      'repeat': _repeat.name,
      'speed': _speed,
      'updatedAt': DateTime.now().millisecondsSinceEpoch,
    });
  }

  Future<void> dispose() async {
    _fadeTimer?.cancel();
    _sleepTimer?.cancel();
    _persistTimer?.cancel();
    await _closeHistory(completed: false, skipped: false);
    for (final sub in _subscriptions.toList()) {
      unawaited(sub.cancel());
    }
    _subscriptions.clear();
    snapshot.dispose();
    unawaited(_engine.dispose());
  }
}
