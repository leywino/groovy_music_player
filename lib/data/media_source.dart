import 'dart:io';
import 'dart:isolate';

import 'package:audio_metadata_reader/audio_metadata_reader.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;

import '../domain/models.dart';

/// One file discovered by a platform media source.
class ScannedTrack {
  ScannedTrack({
    required this.uri,
    required this.title,
    required this.artist,
    required this.album,
    required this.albumArtist,
    required this.genre,
    required this.durationMs,
    required this.trackNumber,
    required this.discNumber,
    required this.year,
    required this.dateAddedMs,
    required this.dateModifiedMs,
    required this.sizeBytes,
    required this.folderPath,
    this.filePath,
    this.mediaStoreId,
    this.albumId,
    this.bitrate = 0,
    this.sampleRate = 0,
    this.channels = 0,
    this.format = '',
    this.replayGainTrack,
    this.replayGainAlbum,
    this.lyrics,
    this.artworkBytes,
    this.artworkKey,
  });

  final String uri;
  final String? filePath;
  final int? mediaStoreId;
  final int? albumId;
  final String title;
  final String artist;
  final String album;
  final String albumArtist;
  final String genre;
  final int durationMs;
  final int trackNumber;
  final int discNumber;
  final int year;
  final int dateAddedMs;
  final int dateModifiedMs;
  final int sizeBytes;
  final String folderPath;
  final int bitrate;
  final int sampleRate;
  final int channels;
  final String format;
  final double? replayGainTrack;
  final double? replayGainAlbum;
  final String? lyrics;
  final Uint8List? artworkBytes;
  final String? artworkKey;

  String get duplicateKey =>
      '${keyOf(title)}|${keyOf(artist)}|${(durationMs / 1000).round()}';

  String get searchText => searchTextFor(
    title: title,
    artist: artist,
    album: album,
    albumArtist: albumArtist,
    genre: genre,
  );

  ScannedTrack copyWith({String? artworkKey}) => ScannedTrack(
    uri: uri,
    filePath: filePath,
    mediaStoreId: mediaStoreId,
    albumId: albumId,
    title: title,
    artist: artist,
    album: album,
    albumArtist: albumArtist,
    genre: genre,
    durationMs: durationMs,
    trackNumber: trackNumber,
    discNumber: discNumber,
    year: year,
    dateAddedMs: dateAddedMs,
    dateModifiedMs: dateModifiedMs,
    sizeBytes: sizeBytes,
    folderPath: folderPath,
    bitrate: bitrate,
    sampleRate: sampleRate,
    channels: channels,
    format: format,
    replayGainTrack: replayGainTrack,
    replayGainAlbum: replayGainAlbum,
    lyrics: lyrics,
    artworkBytes: artworkBytes,
    artworkKey: artworkKey ?? this.artworkKey,
  );
}

abstract interface class MediaSource {
  bool get supportsIncremental;
  Future<List<ScannedTrack>> scan({
    required int sinceMs,
    void Function(int)? onProgress,
  });
  Future<Uint8List?> artworkFor(ScannedTrack track);
}

class AndroidMediaSource implements MediaSource {
  static const _channel = MethodChannel('groovy/media');

  @override
  bool get supportsIncremental => true;

  @override
  Future<List<ScannedTrack>> scan({
    required int sinceMs,
    void Function(int)? onProgress,
  }) async {
    final rows = await _channel.invokeListMethod<Map<Object?, Object?>>(
      'queryAudio',
      {'since': sinceMs > 0 ? sinceMs ~/ 1000 : 0},
    );
    final result = <ScannedTrack>[];
    for (final raw in rows ?? const []) {
      final row = raw.cast<String, Object?>();
      final uri = row['uri'] as String?;
      if (uri == null || uri.isEmpty) continue;
      final filePath = row['filePath'] as String?;
      // MediaStore reports unknown metadata as the literal string '<unknown>'.
      String clean(Object? value) {
        final text = value as String? ?? '';
        return text == '<unknown>' ? '' : text.trim();
      }

      final trackNumber = (row['trackNumber'] as num?)?.toInt() ?? 0;
      result.add(
        ScannedTrack(
          uri: uri,
          filePath: filePath,
          mediaStoreId: (row['mediaStoreId'] as num?)?.toInt(),
          albumId: (row['albumId'] as num?)?.toInt(),
          title: clean(row['title']),
          artist: clean(row['artist']),
          album: clean(row['album']),
          albumArtist: clean(row['albumArtist']),
          genre: clean(row['genre']),
          durationMs: (row['durationMs'] as num?)?.toInt() ?? 0,
          trackNumber: trackNumber > 1000 ? trackNumber % 1000 : trackNumber,
          discNumber: trackNumber > 1000 ? trackNumber ~/ 1000 : 0,
          year: (row['year'] as num?)?.toInt() ?? 0,
          dateAddedMs: (row['dateAdded'] as num?)?.toInt() ?? 0,
          dateModifiedMs: (row['dateModified'] as num?)?.toInt() ?? 0,
          sizeBytes: (row['sizeBytes'] as num?)?.toInt() ?? 0,
          folderPath: row['folderPath'] as String? ?? '',
          bitrate: (row['bitrate'] as num?)?.toInt() ?? 0,
          sampleRate: (row['sampleRate'] as num?)?.toInt() ?? 0,
          format: row['format'] as String? ?? '',
        ),
      );
      onProgress?.call(result.length);
    }
    return result;
  }

  @override
  Future<Uint8List?> artworkFor(ScannedTrack track) async {
    try {
      final bytes = await _channel.invokeMethod<Uint8List>('loadArtwork', {
        'uri': track.uri,
        'size': 1024,
      });
      if (bytes != null && bytes.isNotEmpty) return bytes;
    } on PlatformException {
      // Some devices lack a thumbnail provider; fall back to embedded art.
    }
    if (track.folderPath.isEmpty) return null;
    try {
      final bytes = await _channel.invokeMethod<Uint8List>(
        'loadFolderArtwork',
        {'folder': track.folderPath, 'size': 1024},
      );
      return bytes != null && bytes.isNotEmpty ? bytes : null;
    } on PlatformException {
      return null;
    }
  }
}

/// Scans the app sandbox (Documents and the Groovy music folder) on iOS.
/// iOS does not expose a shared audio library to third-party players, so music
/// is imported into the app container through the Files app or the importer.
class DirectoryMediaSource implements MediaSource {
  DirectoryMediaSource(this.directories);

  final List<Directory> directories;

  static const extensions = {
    '.mp3',
    '.flac',
    '.m4a',
    '.aac',
    '.ogg',
    '.opus',
    '.wav',
    '.aiff',
    '.ape',
    '.wv',
  };

  @override
  bool get supportsIncremental => true;

  @override
  Future<List<ScannedTrack>> scan({
    required int sinceMs,
    void Function(int)? onProgress,
  }) async {
    final files = <File>[];
    final cutoff = sinceMs > 0 ? sinceMs : 0;
    for (final dir in directories) {
      if (!await dir.exists()) continue;
      await for (final entity in dir.list(
        recursive: true,
        followLinks: false,
      )) {
        if (entity is! File) continue;
        if (!extensions.contains(p.extension(entity.path).toLowerCase())) {
          continue;
        }
        // Quick scans only parse files touched since the previous run. Full
        // scans pass 0 and still walk the whole sandbox.
        if (cutoff > 0) {
          try {
            final modified = (await entity.stat()).modified;
            if (modified.millisecondsSinceEpoch < cutoff) continue;
          } catch (_) {
            // A file that disappears mid-scan is skipped.
            continue;
          }
        }
        files.add(entity);
      }
    }
    final result = <ScannedTrack>[];
    // Parsing runs in small batches so the UI isolate stays responsive.
    const batchSize = 24;
    for (var start = 0; start < files.length; start += batchSize) {
      final batch = files.skip(start).take(batchSize).toList();
      final parsed = await Future.wait(
        batch.map((file) => Isolate.run(() => IsolateReader.read(file.path))),
      );
      result.addAll(parsed.whereType<ScannedTrack>());
      onProgress?.call(result.length);
    }
    return result;
  }

  static const _artworkNames = {
    'cover',
    'folder',
    'albumart',
    'front',
    'album',
    'artwork',
  };
  static const _artworkExtensions = {'.jpg', '.jpeg', '.png', '.webp'};

  @override
  Future<Uint8List?> artworkFor(ScannedTrack track) async {
    if (track.artworkBytes != null && track.artworkBytes!.isNotEmpty) {
      return track.artworkBytes;
    }
    final folder = track.folderPath;
    if (folder.isEmpty) return null;
    try {
      final entries = Directory(folder).listSync(followLinks: false);
      final candidates = <File>[];
      for (final entry in entries) {
        if (entry is! File) continue;
        final name = p.basenameWithoutExtension(entry.path).toLowerCase();
        final extension = p.extension(entry.path).toLowerCase();
        if (_artworkNames.contains(name) &&
            _artworkExtensions.contains(extension)) {
          candidates.add(entry);
        }
      }
      if (candidates.isEmpty) return null;
      candidates.sort(
        (a, b) => _artworkNames
            .toList()
            .indexOf(p.basenameWithoutExtension(a.path).toLowerCase())
            .compareTo(
              _artworkNames.toList().indexOf(
                p.basenameWithoutExtension(b.path).toLowerCase(),
              ),
            ),
      );
      return await candidates.first.readAsBytes();
    } catch (_) {
      return null;
    }
  }
}

class IsolateReader {
  static ScannedTrack? read(String path) {
    try {
      final file = File(path);
      final stat = file.statSync();
      final metadata = readMetadata(file, getImage: true);
      final rawTags = readAllMetadata(file, getImage: false);
      double? trackGain;
      double? albumGain;
      if (rawTags is VorbisMetadata) {
        String? first(List<String> values) =>
            values.isEmpty ? null : values.first;
        double? parseGain(String? value) => double.tryParse(
          (value ?? '').replaceAll(RegExp(r'[^0-9+\-.]'), ''),
        );
        trackGain = parseGain(first(rawTags.replayGainTrackGain));
        albumGain = parseGain(first(rawTags.replayGainAlbumGain));
      }
      final picture = metadata.pictures.isNotEmpty
          ? metadata.pictures.first
          : null;
      return ScannedTrack(
        uri: Uri.file(path).toString(),
        filePath: path,
        title: metadata.title?.trim() ?? p.basenameWithoutExtension(path),
        artist: metadata.artist?.trim() ?? '',
        album: metadata.album?.trim() ?? '',
        albumArtist: metadata.albumArtist?.trim() ?? '',
        genre: metadata.genres.join(', '),
        durationMs: metadata.duration?.inMilliseconds ?? 0,
        trackNumber: metadata.trackNumber ?? 0,
        discNumber: metadata.discNumber ?? 0,
        year: metadata.year?.year ?? 0,
        dateAddedMs: stat.changed.millisecondsSinceEpoch,
        dateModifiedMs: stat.modified.millisecondsSinceEpoch,
        sizeBytes: stat.size,
        folderPath: p.dirname(path),
        sampleRate: metadata.sampleRate ?? 0,
        bitrate: metadata.bitrate ?? 0,
        format: p.extension(path).replaceFirst('.', '').toLowerCase(),
        replayGainTrack: trackGain,
        replayGainAlbum: albumGain,
        lyrics: metadata.lyrics,
        artworkBytes: picture?.bytes,
      );
    } catch (_) {
      return null;
    }
  }
}
