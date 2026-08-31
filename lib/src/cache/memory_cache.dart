import 'dart:collection';
import 'dart:typed_data';

/// Entry stored in the in-memory cache.
class MemoryCacheEntry {
  final String key;
  final Uint8List bytes;
  final DateTime accessedAt;

  MemoryCacheEntry({
    required this.key,
    required this.bytes,
    DateTime? accessedAt,
  }) : accessedAt = accessedAt ?? DateTime.now();

  int get sizeInBytes => bytes.lengthInBytes;
}

/// A high-performance, bounded Least-Recently-Used (LRU) in-memory cache for raw image data.
class MemoryCache {
  final int maxBytes;
  final int maxCount;

  final LinkedHashMap<String, MemoryCacheEntry> _entries =
      LinkedHashMap<String, MemoryCacheEntry>();
  int _currentSizeBytes = 0;

  MemoryCache({
    this.maxBytes = 100 * 1024 * 1024, // 100 MB default
    this.maxCount = 250,
  });

  /// Total number of cached items.
  int get count => _entries.length;

  /// Current memory consumption in bytes.
  int get currentSizeBytes => _currentSizeBytes;

  /// Checks if a key exists in memory cache.
  bool contains(String key) => _entries.containsKey(key);

  /// Retrieves an item from memory cache, updating its LRU position.
  Uint8List? get(String key) {
    final entry = _entries.remove(key);
    if (entry == null) return null;

    // Re-insert at the end to mark as most recently used
    _entries[key] = MemoryCacheEntry(
      key: entry.key,
      bytes: entry.bytes,
      accessedAt: DateTime.now(),
    );
    return entry.bytes;
  }

  /// Inserts or updates an entry in the memory cache, evicting oldest if limits are reached.
  void put(String key, Uint8List bytes) {
    if (bytes.lengthInBytes > maxBytes) {
      // Single image is larger than total allowed memory cache; do not cache in memory
      return;
    }

    final existing = _entries.remove(key);
    if (existing != null) {
      _currentSizeBytes -= existing.sizeInBytes;
    }

    _entries[key] = MemoryCacheEntry(key: key, bytes: bytes);
    _currentSizeBytes += bytes.lengthInBytes;

    _evictIfNeeded();
  }

  /// Removes an item by key.
  Uint8List? remove(String key) {
    final entry = _entries.remove(key);
    if (entry != null) {
      _currentSizeBytes -= entry.sizeInBytes;
      return entry.bytes;
    }
    return null;
  }

  /// Clears all entries from the memory cache.
  void clear() {
    _entries.clear();
    _currentSizeBytes = 0;
  }

  void _evictIfNeeded() {
    while (_entries.isNotEmpty &&
        (_currentSizeBytes > maxBytes || _entries.length > maxCount)) {
      final oldestKey = _entries.keys.first;
      final removed = _entries.remove(oldestKey);
      if (removed != null) {
        _currentSizeBytes -= removed.sizeInBytes;
      }
    }
  }
}
