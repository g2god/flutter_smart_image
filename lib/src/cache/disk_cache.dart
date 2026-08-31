import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Metadata stored alongside cached disk files.
class DiskCacheMetadata {
  final String key;
  final int byteLength;
  final DateTime createdAt;
  final DateTime lastAccessedAt;
  final String? etag;
  final String? lastModified;

  DiskCacheMetadata({
    required this.key,
    required this.byteLength,
    required this.createdAt,
    required this.lastAccessedAt,
    this.etag,
    this.lastModified,
  });

  Map<String, dynamic> toJson() => {
        'key': key,
        'byteLength': byteLength,
        'createdAt': createdAt.toIso8601String(),
        'lastAccessedAt': lastAccessedAt.toIso8601String(),
        'etag': etag,
        'lastModified': lastModified,
      };

  factory DiskCacheMetadata.fromJson(Map<String, dynamic> json) =>
      DiskCacheMetadata(
        key: json['key'] as String,
        byteLength: json['byteLength'] as int? ?? 0,
        createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
            DateTime.now(),
        lastAccessedAt:
            DateTime.tryParse(json['lastAccessedAt'] as String? ?? '') ??
                DateTime.now(),
        etag: json['etag'] as String?,
        lastModified: json['lastModified'] as String?,
      );
}

/// A persistent, atomic, bounded disk cache for image binary data.
class DiskCache {
  final int maxBytes;
  final Duration maxAge;
  final Directory? _customDirectory;
  Directory? _resolvedDirectory;
  bool _isCleaning = false;

  DiskCache({
    this.maxBytes = 250 * 1024 * 1024, // 250 MB
    this.maxAge = const Duration(days: 30),
    Directory? directory,
  }) : _customDirectory = directory;

  /// Resolves the cache directory, creating it if it doesn't already exist.
  Future<Directory> get cacheDirectory async {
    if (_customDirectory != null) {
      if (!await _customDirectory.exists()) {
        await _customDirectory.create(recursive: true);
      }
      return _customDirectory;
    }

    if (_resolvedDirectory != null && await _resolvedDirectory!.exists()) {
      return _resolvedDirectory!;
    }

    try {
      final baseDir = await getTemporaryDirectory();
      final dir = Directory(p.join(baseDir.path, 'smart_image_cache'));
      if (!await dir.exists()) {
        await dir.create(recursive: true);
      }
      _resolvedDirectory = dir;
      return dir;
    } catch (e) {
      // Fallback for environments where path_provider is not mocked or unavailable
      final fallbackDir = Directory(p.join(Directory.systemTemp.path, 'smart_image_cache'));
      if (!await fallbackDir.exists()) {
        await fallbackDir.create(recursive: true);
      }
      _resolvedDirectory = fallbackDir;
      return fallbackDir;
    }
  }

  File _getImageFile(Directory dir, String key) =>
      File(p.join(dir.path, '$key.img'));

  File _getMetaFile(Directory dir, String key) =>
      File(p.join(dir.path, '$key.meta'));

  /// Checks if a key exists on disk and is not expired.
  Future<bool> contains(String key) async {
    try {
      final dir = await cacheDirectory;
      final file = _getImageFile(dir, key);
      if (!await file.exists()) return false;

      final metaFile = _getMetaFile(dir, key);
      if (await metaFile.exists()) {
        final meta = await _readMetadata(metaFile);
        if (meta != null && _isExpired(meta)) {
          await remove(key);
          return false;
        }
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Retrieves bytes for a cached image if available and valid.
  Future<Uint8List?> get(String key) async {
    try {
      final dir = await cacheDirectory;
      final file = _getImageFile(dir, key);
      if (!await file.exists()) return null;

      final metaFile = _getMetaFile(dir, key);
      DiskCacheMetadata? meta;
      if (await metaFile.exists()) {
        meta = await _readMetadata(metaFile);
        if (meta != null && _isExpired(meta)) {
          await remove(key);
          return null;
        }
      }

      final bytes = await file.readAsBytes();
      if (bytes.isEmpty) {
        await remove(key);
        return null;
      }

      // Update last accessed time asynchronously
      _touch(dir, key, meta, bytes.lengthInBytes);

      return bytes;
    } catch (e) {
      debugPrint('SmartImage DiskCache get error: $e');
      return null;
    }
  }

  /// Saves image bytes to disk atomically using a temp file and rename.
  Future<void> put(
    String key,
    Uint8List bytes, {
    String? etag,
    String? lastModified,
  }) async {
    if (bytes.isEmpty || bytes.lengthInBytes > maxBytes) return;

    try {
      final dir = await cacheDirectory;
      final tempFile = File(
        p.join(dir.path, '$key.tmp_${DateTime.now().microsecondsSinceEpoch}'),
      );

      // Write to temp file first
      await tempFile.writeAsBytes(bytes, flush: true);

      final targetFile = _getImageFile(dir, key);
      // Atomic rename
      await tempFile.rename(targetFile.path);

      // Write metadata
      final meta = DiskCacheMetadata(
        key: key,
        byteLength: bytes.lengthInBytes,
        createdAt: DateTime.now(),
        lastAccessedAt: DateTime.now(),
        etag: etag,
        lastModified: lastModified,
      );
      final metaFile = _getMetaFile(dir, key);
      await metaFile.writeAsString(jsonEncode(meta.toJson()), flush: true);

      // Trigger background eviction check
      _scheduleClean();
    } catch (e) {
      debugPrint('SmartImage DiskCache put error: $e');
    }
  }

  /// Gets cached metadata for revalidation headers (e.g. If-None-Match).
  Future<DiskCacheMetadata?> getMetadata(String key) async {
    try {
      final dir = await cacheDirectory;
      final metaFile = _getMetaFile(dir, key);
      if (await metaFile.exists()) {
        return await _readMetadata(metaFile);
      }
    } catch (_) {}
    return null;
  }

  /// Removes a cached file and its metadata.
  Future<void> remove(String key) async {
    try {
      final dir = await cacheDirectory;
      final file = _getImageFile(dir, key);
      if (await file.exists()) {
        await file.delete();
      }
      final metaFile = _getMetaFile(dir, key);
      if (await metaFile.exists()) {
        await metaFile.delete();
      }
    } catch (_) {}
  }

  /// Clears the entire disk cache directory.
  Future<void> clear() async {
    try {
      final dir = await cacheDirectory;
      if (await dir.exists()) {
        final entities = await dir.list().toList();
        for (final entity in entities) {
          try {
            await entity.delete(recursive: true);
          } catch (_) {}
        }
      }
    } catch (e) {
      debugPrint('SmartImage DiskCache clear error: $e');
    }
  }

  /// Computes the total size in bytes of all cached disk files.
  Future<int> getSizeInBytes() async {
    try {
      final dir = await cacheDirectory;
      if (!await dir.exists()) return 0;
      int total = 0;
      final entities = await dir.list().toList();
      for (final entity in entities) {
        if (entity is File) {
          total += await entity.length();
        }
      }
      return total;
    } catch (_) {
      return 0;
    }
  }

  bool _isExpired(DiskCacheMetadata meta) {
    return DateTime.now().difference(meta.createdAt) > maxAge;
  }

  Future<DiskCacheMetadata?> _readMetadata(File metaFile) async {
    try {
      final content = await metaFile.readAsString();
      final data = jsonDecode(content) as Map<String, dynamic>;
      return DiskCacheMetadata.fromJson(data);
    } catch (_) {
      return null;
    }
  }

  void _touch(Directory dir, String key, DiskCacheMetadata? meta, int byteLength) {
    final metaFile = _getMetaFile(dir, key);
    final updated = DiskCacheMetadata(
      key: key,
      byteLength: byteLength,
      createdAt: meta?.createdAt ?? DateTime.now(),
      lastAccessedAt: DateTime.now(),
      etag: meta?.etag,
      lastModified: meta?.lastModified,
    );
    metaFile.writeAsString(jsonEncode(updated.toJson())).catchError((_) => metaFile);
  }

  void _scheduleClean() {
    if (_isCleaning) return;
    _isCleaning = true;
    Future.microtask(() async {
      try {
        await _clean();
      } finally {
        _isCleaning = false;
      }
    });
  }

  Future<void> _clean() async {
    try {
      final dir = await cacheDirectory;
      if (!await dir.exists()) return;

      final entities = await dir.list().toList();
      final imageFiles = <File>[];
      int totalSize = 0;

      for (final entity in entities) {
        if (entity is File) {
          if (entity.path.endsWith('.tmp_')) {
            // Clean orphaned temp files older than 10 minutes
            final stat = await entity.stat();
            if (DateTime.now().difference(stat.modified) > const Duration(minutes: 10)) {
              await entity.delete();
            }
          } else if (entity.path.endsWith('.img')) {
            imageFiles.add(entity);
            totalSize += await entity.length();
          }
        }
      }

      if (totalSize > maxBytes) {
        // Sort files by last modified / accessed time ascending (oldest first)
        final stats = <File, FileStat>{};
        for (final file in imageFiles) {
          stats[file] = await file.stat();
        }
        imageFiles.sort((a, b) => stats[a]!.accessed.compareTo(stats[b]!.accessed));

        for (final file in imageFiles) {
          if (totalSize <= maxBytes * 0.8) break; // Purge down to 80% threshold
          final length = await file.length();
          final key = p.basenameWithoutExtension(file.path);
          await remove(key);
          totalSize -= length;
        }
      }
    } catch (e) {
      debugPrint('SmartImage DiskCache clean error: $e');
    }
  }
}
