import 'dart:async';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Content-addressed album artwork on disk, bounded by the number of albums.
class ArtworkStore {
  ArtworkStore._(this.directory);

  final Directory directory;

  @visibleForTesting
  factory ArtworkStore.forTesting(Directory directory) =>
      ArtworkStore._(directory);

  static Future<ArtworkStore> open() async {
    final base = await getApplicationSupportDirectory();
    final dir = Directory(p.join(base.path, 'artwork'));
    await dir.create(recursive: true);
    return ArtworkStore._(dir);
  }

  File? fileFor(String? key) {
    if (key == null || key.isEmpty) return null;
    final file = File(p.join(directory.path, '$key.jpg'));
    return file.existsSync() ? file : null;
  }

  Future<String> save(Uint8List bytes) async {
    final digest = md5.convert(bytes).toString();
    final file = File(p.join(directory.path, '$digest.jpg'));
    if (!await file.exists()) {
      await file.writeAsBytes(bytes, flush: true);
    }
    return digest;
  }

  /// Deletes artwork no longer referenced by any track.
  Future<void> prune(Set<String> usedKeys) async {
    if (!await directory.exists()) return;
    await for (final entity in directory.list()) {
      if (entity is! File) continue;
      final key = p.basenameWithoutExtension(entity.path);
      if (!usedKeys.contains(key)) {
        try {
          await entity.delete();
        } catch (_) {
          // A concurrent read may hold the file; it will be pruned next time.
        }
      }
    }
  }
}
