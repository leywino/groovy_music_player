import 'dart:async';

import 'package:groovy_music_player/domain/models.dart';
import 'package:groovy_music_player/playback/audio_engine.dart';
import 'package:just_audio/just_audio.dart';

Track testTrack(
  int id, {
  String? title,
  String? artist,
  String? album,
  String? genre,
  Duration duration = const Duration(minutes: 3),
  String? artworkKey,
  double? replayGain,
}) {
  final resolvedArtist = artist ?? 'Artist $id';
  final resolvedAlbum = album ?? 'Album';
  return Track(
    id: id,
    path: 'file:///music/$id.mp3',
    filePath: '/music/$id.mp3',
    title: title ?? 'Track $id',
    artist: resolvedArtist,
    album: resolvedAlbum,
    albumArtist: resolvedArtist,
    albumKey: '$resolvedArtist|$resolvedAlbum',
    artistKey: resolvedArtist.toLowerCase(),
    genre: genre ?? 'Rock',
    folderPath: '/music',
    duration: duration,
    trackNumber: id,
    discNumber: 1,
    year: 2024,
    dateAdded: DateTime(2024, 1, id),
    isFavorite: false,
    rating: 0,
    playCount: 0,
    lastPlayedAt: null,
    artworkKey: artworkKey,
    bitrate: 320,
    sampleRate: 44100,
    channels: 2,
    format: 'mp3',
    sizeBytes: 1000,
    mediaStoreId: id,
    replayGainTrack: replayGain,
  );
}

class FakeAudioEngine implements AudioEngine {
  final _index = StreamController<int>.broadcast();
  final _position = StreamController<Duration>.broadcast();
  final _duration = StreamController<Duration?>.broadcast();
  final _playing = StreamController<bool>.broadcast();
  final _processing = StreamController<ProcessingState>.broadcast();
  final _error = StreamController<Object>.broadcast();
  final _session = StreamController<int?>.broadcast();

  List<String> loaded = [];
  int loadCount = 0;
  int? lastInitialIndex;
  Duration lastInitialPosition = Duration.zero;
  double volume = 1;
  double speed = 1;

  @override
  Duration position = Duration.zero;
  @override
  Duration? duration = const Duration(minutes: 3);
  @override
  int currentIndex = 0;
  @override
  bool playing = false;
  @override
  int? androidSessionId;

  @override
  Stream<int> get indexStream => _index.stream;
  @override
  Stream<Duration> get positionStream => _position.stream;
  @override
  Stream<Duration?> get durationStream => _duration.stream;
  @override
  Stream<bool> get playingStream => _playing.stream;
  @override
  Stream<ProcessingState> get processingStream => _processing.stream;
  @override
  Stream<Object> get errorStream => _error.stream;
  @override
  Stream<int?> get androidSessionIdStream => _session.stream;

  @override
  Future<void> load(
    List<String> uris, {
    int initialIndex = 0,
    Duration initialPosition = Duration.zero,
  }) async {
    loaded = List.of(uris);
    loadCount++;
    lastInitialIndex = initialIndex;
    lastInitialPosition = initialPosition;
    currentIndex = initialIndex;
    position = initialPosition;
    duration = const Duration(minutes: 3);
    _index.add(currentIndex);
    _duration.add(duration);
    _position.add(position);
  }

  @override
  Future<void> play() async {
    playing = true;
    _playing.add(true);
  }

  @override
  Future<void> pause() async {
    playing = false;
    _playing.add(false);
  }

  @override
  Future<void> seekTo(Duration to) async {
    position = to;
    _position.add(to);
  }

  @override
  Future<void> seekToIndex(
    int index, {
    Duration position = Duration.zero,
  }) async {
    currentIndex = index;
    this.position = position;
    _index.add(index);
    _position.add(position);
  }

  @override
  Future<void> setVolume(double value) async {
    volume = value;
  }

  @override
  Future<void> setSpeed(double value) async {
    speed = value;
  }

  @override
  Future<void> stop() async {
    playing = false;
    _playing.add(false);
  }

  void complete() => _processing.add(ProcessingState.completed);

  void emitPosition(Duration value) {
    position = value;
    _position.add(value);
  }

  @override
  Future<void> dispose() async {
    // Broadcast controllers can wait on their listeners' event-loop delivery;
    // tests do not need to await that teardown.
    unawaited(_index.close());
    unawaited(_position.close());
    unawaited(_duration.close());
    unawaited(_playing.close());
    unawaited(_processing.close());
    unawaited(_error.close());
    unawaited(_session.close());
  }
}

class MemoryPersistence implements PlaybackPersistence {
  Map<String, dynamic>? state;
  int writes = 0;

  @override
  Future<Map<String, dynamic>?> read() async => state;

  @override
  Future<void> write(Map<String, dynamic> value) async {
    state = value;
    writes++;
  }

  @override
  Future<void> clear() async {
    state = null;
  }
}

class RecordedHistory {
  RecordedHistory(this.trackId, this.historyId);
  final int trackId;
  final int historyId;
  final List<int> progress = [];
  bool completed = false;
  bool skipped = false;
}

class FakeHistory implements PlaybackHistory {
  final List<RecordedHistory> records = [];
  int _next = 1;

  @override
  Future<int> recordStart(int trackId) async {
    final record = RecordedHistory(trackId, _next++);
    records.add(record);
    return record.historyId;
  }

  @override
  Future<void> updateProgress(int historyId, int msPlayed) async {
    for (final record in records) {
      if (record.historyId == historyId) record.progress.add(msPlayed);
    }
  }

  @override
  Future<void> finish(
    int historyId, {
    required int msPlayed,
    required bool completed,
    required bool skipped,
    int? trackId,
  }) async {
    for (final record in records) {
      if (record.historyId == historyId) {
        record.completed = completed;
        record.skipped = skipped;
      }
    }
  }
}
