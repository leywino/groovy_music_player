import 'dart:async';

import 'package:audio_service/audio_service.dart';

import '../domain/models.dart';
import 'playback_service.dart';

class GroovyAudioHandler extends BaseAudioHandler
    with QueueHandler, SeekHandler {
  GroovyAudioHandler(this._service, this._artworkUriFor) {
    _service.snapshot.addListener(_onSnapshot);
    _service.init();
    _publishQueue();
    _onSnapshot();
  }

  final PlaybackService _service;
  final Uri? Function(Track track) _artworkUriFor;

  Future<void> restoreQueue() async {
    await _service.restore();
    _publishQueue();
    _onSnapshot();
  }

  MediaItem _mediaItem(Track track) => MediaItem(
    id: '${track.id}',
    title: track.title,
    artist: track.displayArtist,
    album: track.displayAlbum,
    duration: track.duration,
    artUri: _artworkUriFor(track),
    genre: track.genre.isEmpty ? null : track.genre,
    extras: {
      'path': track.path,
      'albumKey': track.albumKey,
      'artistKey': track.artistKey,
    },
  );

  void _publishQueue() {
    queue.add(_service.queue.map(_mediaItem).toList());
  }

  void _onSnapshot() {
    final snap = _service.snapshot.value;
    final track = snap.current;
    final queueList = _service.queue;
    final current = queue.value;
    if (track != null) {
      mediaItem.add(_mediaItem(track));
    } else {
      mediaItem.add(null);
    }
    if (current.length != queueList.length ||
        (track != null &&
            snap.index >= 0 &&
            snap.index < current.length &&
            current[snap.index].id != '${track.id}')) {
      _publishQueue();
    }
    playbackState.add(
      PlaybackState(
        controls: [
          MediaControl.skipToPrevious,
          if (snap.playing) MediaControl.pause else MediaControl.play,
          MediaControl.skipToNext,
        ],
        systemActions: const {
          MediaAction.seek,
          MediaAction.setSpeed,
          MediaAction.stop,
        },
        androidCompactActionIndices: const [0, 1, 2],
        processingState: snap.buffering
            ? AudioProcessingState.buffering
            : (track == null
                  ? AudioProcessingState.idle
                  : AudioProcessingState.ready),
        playing: snap.playing,
        updatePosition: snap.position,
        bufferedPosition: snap.position,
        speed: snap.speed,
      ),
    );
  }

  @override
  Future<void> play() => _service.play();

  @override
  Future<void> pause() => _service.pause();

  @override
  Future<void> seek(Duration position) => _service.seek(position);

  @override
  Future<void> skipToNext() => _service.next();

  @override
  Future<void> skipToPrevious() => _service.previous();

  @override
  Future<void> stop() async {
    await _service.pause();
    await super.stop();
  }

  @override
  Future<void> setSpeed(double speed) => _service.setSpeed(speed);

  @override
  Future<void> customAction(String name, [Map<String, dynamic>? extras]) async {
    switch (name) {
      case 'toggleShuffle':
        await _service.toggleShuffle();
      case 'cycleRepeat':
        await _service.cycleRepeat();
      case 'setQueue':
        final index = extras?['index'] as int? ?? 0;
        await _service.seekToIndex(index);
      default:
        await super.customAction(name, extras);
    }
  }

  PlaybackService get playback => _service;
}
