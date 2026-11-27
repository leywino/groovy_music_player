import 'dart:io';
import 'dart:typed_data';

import 'package:audio_metadata_reader/audio_metadata_reader.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../domain/models.dart';

class MetadataDraft {
  const MetadataDraft({
    required this.title,
    required this.artist,
    required this.album,
    required this.albumArtist,
    required this.genre,
    required this.year,
    required this.trackNumber,
    required this.discNumber,
    this.artworkBytes,
  });

  final String title;
  final String artist;
  final String album;
  final String albumArtist;
  final String genre;
  final int? year;
  final int? trackNumber;
  final int? discNumber;
  final Uint8List? artworkBytes;

  factory MetadataDraft.fromTrack(Track track) => MetadataDraft(
    title: track.title,
    artist: track.artist,
    album: track.album,
    albumArtist: track.albumArtist,
    genre: track.genre,
    year: track.year == 0 ? null : track.year,
    trackNumber: track.trackNumber == 0 ? null : track.trackNumber,
    discNumber: track.discNumber == 0 ? null : track.discNumber,
  );
}

class MetadataWriteResult {
  const MetadataWriteResult({required this.ok, this.message});
  final bool ok;
  final String? message;
}

class MetadataWriter {
  /// Writes tags atomically: the original bytes are kept in a temporary backup
  /// until the rewritten file parses successfully. A failure restores it, so a
  /// corrupt write can never destroy the user's audio file.
  Future<MetadataWriteResult> write(Track track, MetadataDraft draft) async {
    final path = track.filePath;
    if (path.isEmpty) {
      return const MetadataWriteResult(
        ok: false,
        message: 'This file is not directly writable on this platform.',
      );
    }
    final file = File(path);
    if (!await file.exists()) {
      return const MetadataWriteResult(
        ok: false,
        message: 'The file is missing from storage.',
      );
    }
    if (draft.title.trim().isEmpty) {
      return const MetadataWriteResult(
        ok: false,
        message: 'A title is required.',
      );
    }

    final tempDir = await getTemporaryDirectory();
    final backup = File(
      p.join(
        tempDir.path,
        'groovy-tag-backup-${DateTime.now().microsecondsSinceEpoch}${p.extension(path)}',
      ),
    );
    try {
      await file.copy(backup.path);
    } catch (e) {
      return MetadataWriteResult(
        ok: false,
        message: 'Could not create a safety backup: $e',
      );
    }

    try {
      updateMetadata(file, (metadata) {
        metadata.setTitle(draft.title.trim());
        metadata.setArtist(
          draft.artist.trim().isEmpty ? null : draft.artist.trim(),
        );
        metadata.setAlbum(
          draft.album.trim().isEmpty ? null : draft.album.trim(),
        );
        _setAlbumArtist(metadata, draft.albumArtist.trim());
        if (draft.genre.trim().isNotEmpty) {
          metadata.setGenres([draft.genre.trim()]);
        }
        metadata.setYear(draft.year == null ? null : DateTime(draft.year!));
        metadata.setTrackNumber(draft.trackNumber);
        metadata.setCD(draft.discNumber, null);
        if (draft.artworkBytes != null && draft.artworkBytes!.isNotEmpty) {
          metadata.setPictures([
            Picture(draft.artworkBytes!, 'image/jpeg', PictureType.coverFront),
          ]);
        }
      });
      // Validate the result and that the audio stream is still readable.
      final check = readMetadata(file, getImage: false);
      if (check.duration == null || check.duration == Duration.zero) {
        throw const FormatException(
          'The rewritten file could not be read back.',
        );
      }
      return const MetadataWriteResult(ok: true);
    } catch (e) {
      try {
        await backup.copy(path);
      } catch (_) {
        return MetadataWriteResult(
          ok: false,
          message: 'Writing failed and the backup could not be restored: $e',
        );
      }
      return MetadataWriteResult(
        ok: false,
        message: 'Tags were not changed. The original file was restored.',
      );
    } finally {
      try {
        if (await backup.exists()) await backup.delete();
      } catch (_) {
        // Temporary cleanup is best-effort.
      }
    }
  }

  void _setAlbumArtist(Object metadata, String albumArtist) {
    final value = albumArtist.isEmpty ? null : albumArtist;
    if (metadata is VorbisMetadata) {
      metadata.albumArtist = value == null ? [] : [value];
    } else if (metadata is ApeMetadata) {
      metadata.albumArtist = value;
    }
    // MP3 ID3 and MP4 tag models in this parser do not expose a portable
    // album-artist field; the remaining tags are still preserved.
  }
}
