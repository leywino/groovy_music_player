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
  final Map<String, Uint8List> _memoryImages = {};

  @visibleForTesting
  factory ArtworkStore.forTesting(Directory directory) =>
      ArtworkStore._(directory);

  /// Supplies artwork bytes directly so widget tests never depend on file
  /// decoding timing in the test binding.
  @visibleForTesting
  void useMemoryImage(String key, Uint8List bytes) {
    _memoryImages[key] = bytes;
  }

  Uint8List? memoryImage(String key) => _memoryImages[key];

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

  static const androidFileProviderAuthority = 'com.leywin.groovy.fileprovider';

  /// Artwork URI suitable for the media session and notification.
  ///
  /// Android's SystemUI cannot read the app-private file path; the FileProvider
  /// declared in the manifest exposes the same cache as a grantable content
  /// URI. Other platforms keep the file URI.
  Uri? notificationUriFor(String? key) {
    final file = fileFor(key);
    if (file == null) return null;
    if (Platform.isAndroid) {
      return Uri(
        scheme: 'content',
        host: androidFileProviderAuthority,
        pathSegments: ['artwork', p.basename(file.path)],
      );
    }
    return file.uri;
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
