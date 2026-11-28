import 'dart:async';

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';

import '../core/artwork/artwork_store.dart';
import '../core/db/groovy_database.dart';
import '../domain/models.dart';
import 'media_source.dart';

class ScanProgress {
  const ScanProgress({
    required this.phase,
    this.processed = 0,
    this.total = 0,
    this.detail = '',
  });

  final ScanPhase phase;
  final int processed;
  final int total;
  final String detail;

  double get fraction => total == 0 ? 0 : (processed / total).clamp(0, 1);
}

enum ScanPhase { discovering, comparing, metadata, artwork, finishing }

class ScanReport {
  const ScanReport({
    required this.added,
    required this.updated,
    required this.removed,
    required this.artworkFound,
    required this.duration,
    required this.cancelled,
  });
  final int added;
  final int updated;
  final int removed;
  final int artworkFound;
  final Duration duration;
  final bool cancelled;

  String get summary {
    final parts = <String>[];
    if (added > 0) parts.add('$added added');
    if (updated > 0) parts.add('$updated updated');
    if (removed > 0) parts.add('$removed removed');
    if (parts.isEmpty) return 'Library is up to date';
    return parts.join(' · ');
  }
}

class ScanService {
  ScanService(
    this._db,
    this._source,
    this._artwork, {
    List<String> Function()? excludedFolders,
  }) : _excludedFolders = excludedFolders ?? (() => const []);

  final GroovyDatabase _db;
  final MediaSource _source;
  final ArtworkStore _artwork;
  final List<String> Function() _excludedFolders;

  bool _isExcluded(String folderPath) {
    final folder = folderPath.replaceAll('\\', '/').toLowerCase();
    for (final raw in _excludedFolders()) {
      final excluded = raw
          .trim()
          .replaceAll('\\', '/')
          .toLowerCase()
          .replaceFirst(RegExp(r'/+$'), '');
      if (excluded.isEmpty) continue;
      if (folder == excluded || folder.startsWith('$excluded/')) return true;
    }
    return false;
  }

  bool _cancelled = false;
  bool _running = false;

  bool get isRunning => _running;

  void cancel() => _cancelled = true;

  Future<int> _lastScanAt() async {
    final row = await (_db.select(
      _db.appMeta,
    )..where((t) => t.key.equals('last_scan_at'))).getSingleOrNull();
    return int.tryParse(row?.value ?? '') ?? 0;
  }

  Future<ScanReport> scan({
    required bool full,
    ValueChanged<ScanProgress>? onProgress,
  }) async {
    if (_running) {
      throw StateError('A library scan is already running');
    }
    _running = true;
    _cancelled = false;
    final stopwatch = Stopwatch()..start();
    var added = 0, updated = 0, removed = 0, artworkFound = 0;

    try {
      onProgress?.call(const ScanProgress(phase: ScanPhase.discovering));
      final lastScan = await _lastScanAt();
      final since = full || lastScan == 0 ? 0 : lastScan - 120000;
      final discovered = (await _source.scan(
        sinceMs: since,
        onProgress: (count) => onProgress?.call(
          ScanProgress(phase: ScanPhase.discovering, processed: count),
        ),
      )).where((track) => !_isExcluded(track.folderPath)).toList();

      if (_cancelled) {
        return _cancelledReport(
          stopwatch,
          added,
          updated,
          removed,
          artworkFound,
        );
      }

      final existingRows = await _db.select(_db.tracks).get();
      final existingByPath = {for (final row in existingRows) row.path: row};
      final seenPaths = <String>{};
      final changed = <ScannedTrack>[];
      final allDiscovered = <ScannedTrack>[];

      onProgress?.call(
        ScanProgress(
          phase: ScanPhase.comparing,
          processed: 0,
          total: discovered.length,
        ),
      );

      for (var i = 0; i < discovered.length; i++) {
        final item = discovered[i];
        seenPaths.add(item.uri);
        allDiscovered.add(item);
        final old = existingByPath[item.uri];
        if (old == null ||
            old.dateModified != item.dateModifiedMs ||
            old.sizeBytes != item.sizeBytes) {
          changed.add(item);
        }
        if (i % 250 == 0) {
          onProgress?.call(
            ScanProgress(
              phase: ScanPhase.comparing,
              processed: i,
              total: discovered.length,
            ),
          );
        }
      }

      // Artwork is deduplicated per album. Android thumbnails are fetched from
      // MediaStore; on iOS the embedded image already came from the parser.
      final artworkByKey = <String, String>{};
      final artworkCandidates = <String, List<ScannedTrack>>{};
      for (final row in existingRows) {
        if (row.artworkKey != null && row.artworkKey!.isNotEmpty) {
          artworkByKey[row.albumKey] = row.artworkKey!;
        }
      }
      for (final item in allDiscovered) {
        final albumKey = _albumKey(item);
        final old = existingByPath[item.uri];
        if (old?.artworkKey != null && old!.artworkKey!.isNotEmpty) {
          artworkByKey.putIfAbsent(albumKey, () => old.artworkKey!);
        }
        if (!artworkByKey.containsKey(albumKey)) {
          final candidates = artworkCandidates.putIfAbsent(albumKey, () => []);
          if (candidates.length < 6) candidates.add(item);
        }
      }

      final artworkKeys = <String, String>{};
      final queue = artworkCandidates.entries.toList();
      onProgress?.call(
        ScanProgress(
          phase: ScanPhase.artwork,
          processed: 0,
          total: queue.length,
        ),
      );
      for (var i = 0; i < queue.length; i++) {
        if (_cancelled) break;
        final albumKey = queue[i].key;
        if (artworkByKey.containsKey(albumKey)) {
          artworkKeys[albumKey] = artworkByKey[albumKey]!;
          continue;
        }
        // A folder can mix tracks with and without embedded art. Try a few
        // distinct tracks per album instead of trusting the first one.
        final candidates = queue[i].value
          ..sort(
            (a, b) =>
                (b.artworkBytes?.isNotEmpty == true ? 1 : 0) -
                (a.artworkBytes?.isNotEmpty == true ? 1 : 0),
          );
        for (final item in candidates.take(4)) {
          try {
            final bytes = item.artworkBytes ?? await _source.artworkFor(item);
            if (bytes != null && bytes.isNotEmpty) {
              final key = await _artwork.save(bytes);
              artworkByKey[albumKey] = key;
              artworkKeys[albumKey] = key;
              artworkFound++;
              break;
            }
          } catch (_) {
            // Artwork failures never block indexing.
          }
        }
        if (i % 5 == 0) {
          onProgress?.call(
            ScanProgress(
              phase: ScanPhase.artwork,
              processed: i,
              total: queue.length,
            ),
          );
        }
      }

      onProgress?.call(
        ScanProgress(
          phase: ScanPhase.metadata,
          processed: 0,
          total: changed.length,
        ),
      );

      await _db.transaction(() async {
        for (var i = 0; i < changed.length; i++) {
          if (_cancelled) break;
          final item = changed[i];
          final old = existingByPath[item.uri];
          final key = artworkByKey[_albumKey(item)];
          if (old == null) {
            await _db
                .into(_db.tracks)
                .insert(
                  _companion(item, key: key),
                  mode: InsertMode.insertOrIgnore,
                );
            added++;
          } else {
            await (_db.update(_db.tracks)..where((t) => t.id.equals(old.id)))
                .write(_metadataCompanion(item, key: key));
            updated++;
          }
          if (i % 100 == 0) {
            onProgress?.call(
              ScanProgress(
                phase: ScanPhase.metadata,
                processed: i,
                total: changed.length,
              ),
            );
          }
        }

        if (!_cancelled) {
          for (final row in existingRows) {
            final present = seenPaths.contains(row.path);
            if (!present && full && !row.isMissing) {
              await (_db.update(_db.tracks)..where((t) => t.id.equals(row.id)))
                  .write(const TracksCompanion(isMissing: Value(true)));
              removed++;
            } else if (present && row.isMissing) {
              await (_db.update(_db.tracks)..where((t) => t.id.equals(row.id)))
                  .write(const TracksCompanion(isMissing: Value(false)));
            }
          }
        }
      });

      // A cancelled scan must not advance the incremental watermark, otherwise
      // files skipped after cancellation would never be revisited.
      if (_cancelled) {
        return _cancelledReport(
          stopwatch,
          added,
          updated,
          removed,
          artworkFound,
        );
      }

      // Point all tracks at album artwork discovered in this run, including
      // rows whose metadata did not change but previously lacked artwork.
      for (final entry in artworkKeys.entries) {
        await (_db.update(_db.tracks)..where(
              (t) =>
                  t.albumKey.equals(entry.key) &
                  (t.artworkKey.isNull() |
                      t.artworkKey.equals(entry.value).not()),
            ))
            .write(TracksCompanion(artworkKey: Value(entry.value)));
      }

      if (full) {
        final used =
            await (_db.selectOnly(_db.tracks)
                  ..addColumns([_db.tracks.artworkKey]))
                .map((row) => row.read(_db.tracks.artworkKey))
                .get();
        await _artwork.prune(used.whereType<String>().toSet());
      }

      await _setMeta(
        'last_scan_at',
        DateTime.now().millisecondsSinceEpoch.toString(),
      );
      await _setMeta(
        'last_scan_summary',
        added + updated + removed == 0
            ? 'up_to_date'
            : '$added/$updated/$removed',
      );

      onProgress?.call(
        ScanProgress(
          phase: ScanPhase.finishing,
          processed: changed.length,
          total: changed.length,
        ),
      );

      return ScanReport(
        added: added,
        updated: updated,
        removed: removed,
        artworkFound: artworkFound,
        duration: stopwatch.elapsed,
        cancelled: _cancelled,
      );
    } finally {
      _running = false;
      _cancelled = false;
    }
  }

  ScanReport _cancelledReport(
    Stopwatch watch,
    int added,
    int updated,
    int removed,
    int artwork,
  ) => ScanReport(
    added: added,
    updated: updated,
    removed: removed,
    artworkFound: artwork,
    duration: watch.elapsed,
    cancelled: true,
  );

  String _albumKey(ScannedTrack item) {
    final artist = item.albumArtist.trim().isEmpty
        ? item.artist.trim()
        : item.albumArtist.trim();
    return '${keyOf(artist)}|${keyOf(item.album)}';
  }

  TracksCompanion _companion(ScannedTrack item, {String? key}) {
    final albumArtist = item.albumArtist.trim().isEmpty
        ? item.artist.trim()
        : item.albumArtist.trim();
    return TracksCompanion.insert(
      path: item.uri,
      filePath: Value(item.filePath ?? ''),
      mediaStoreId: Value(item.mediaStoreId),
      title: item.title.isEmpty ? 'Untitled' : item.title,
      album: Value(item.album),
      albumKey: Value(_albumKey(item)),
      albumArtist: Value(albumArtist),
      artist: Value(item.artist),
      artistKey: Value(keyOf(item.artist)),
      genre: Value(item.genre),
      folderKey: Value(keyOf(item.folderPath)),
      folderPath: Value(item.folderPath),
      trackNumber: Value(item.trackNumber),
      discNumber: Value(item.discNumber),
      durationMs: Value(item.durationMs),
      year: Value(item.year),
      bitrate: Value(item.bitrate),
      sampleRate: Value(item.sampleRate),
      channels: Value(item.channels),
      format: Value(item.format),
      sizeBytes: Value(item.sizeBytes),
      dateAdded: Value(item.dateAddedMs),
      dateModified: Value(item.dateModifiedMs),
      artworkKey: Value(key),
      searchText: Value(item.searchText),
      replayGainTrack: Value(item.replayGainTrack),
      replayGainAlbum: Value(item.replayGainAlbum),
      duplicateKey: Value(item.duplicateKey),
      lyrics: Value(item.lyrics),
    );
  }

  TracksCompanion _metadataCompanion(ScannedTrack item, {String? key}) {
    final albumArtist = item.albumArtist.trim().isEmpty
        ? item.artist.trim()
        : item.albumArtist.trim();
    return TracksCompanion(
      title: Value(item.title.isEmpty ? 'Untitled' : item.title),
      album: Value(item.album),
      albumKey: Value(_albumKey(item)),
      albumArtist: Value(albumArtist),
      artist: Value(item.artist),
      artistKey: Value(keyOf(item.artist)),
      genre: Value(item.genre),
      folderKey: Value(keyOf(item.folderPath)),
      folderPath: Value(item.folderPath),
      trackNumber: Value(item.trackNumber),
      discNumber: Value(item.discNumber),
      durationMs: Value(item.durationMs),
      year: Value(item.year),
      bitrate: Value(item.bitrate),
      sampleRate: Value(item.sampleRate),
      channels: Value(item.channels),
      format: Value(item.format),
      sizeBytes: Value(item.sizeBytes),
      dateModified: Value(item.dateModifiedMs),
      artworkKey: Value(key),
      searchText: Value(item.searchText),
      mediaStoreId: Value(item.mediaStoreId),
      filePath: Value(item.filePath ?? ''),
      duplicateKey: Value(item.duplicateKey),
      replayGainTrack: Value(item.replayGainTrack),
      replayGainAlbum: Value(item.replayGainAlbum),
      lyrics: Value(item.lyrics),
      isMissing: const Value(false),
    );
  }

  Future<void> _setMeta(String key, String value) async {
    await _db
        .into(_db.appMeta)
        .insertOnConflictUpdate(
          AppMetaCompanion.insert(key: key, value: value),
        );
  }
}
