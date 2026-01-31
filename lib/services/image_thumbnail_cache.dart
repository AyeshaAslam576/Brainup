import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;

/// Target size for list tile thumbnails (56 logical px; 2x = 112).
const int kThumbnailSize = 112;

/// Max number of thumbnails to keep in memory (LRU eviction).
const int kThumbnailCacheMaxSize = 100;

/// Generates a thumbnail for [path] in an isolate. Returns JPEG bytes or null on failure.
/// Used via [compute]; must be top-level.
Future<List<int>?> generateThumbnailInIsolate(String path) async {
  try {
    final file = File(path);
    if (!file.existsSync()) return null;
    final bytes = await file.readAsBytes();
    final decoded = img.decodeImage(bytes);
    if (decoded == null) return null;
    final resized = img.copyResize(
      decoded,
      width: kThumbnailSize,
      height: kThumbnailSize,
      interpolation: img.Interpolation.linear,
    );
    return img.encodeJpg(resized, quality: 85);
  } catch (_) {
    return null;
  }
}

/// In-memory LRU cache for image thumbnails. Generates thumbnails in an isolate
/// to keep list scrolling smooth when many images are present.
class ImageThumbnailCache {
  ImageThumbnailCache({
    this.maxSize = kThumbnailCacheMaxSize,
  });

  final int maxSize;
  final Map<String, List<int>> _cache = {};
  final List<String> _order = [];

  /// Returns thumbnail bytes for [path], or null if unavailable.
  /// Uses cache on hit; on miss, generates in isolate and caches.
  Future<List<int>?> getThumbnail(String path) async {
    if (_cache.containsKey(path)) {
      _order.remove(path);
      _order.add(path);
      return _cache[path];
    }
    final bytes = await compute(generateThumbnailInIsolate, path);
    if (bytes == null) return null;
    _cache[path] = bytes;
    _order.add(path);
    while (_order.length > maxSize) {
      final oldest = _order.removeAt(0);
      _cache.remove(oldest);
    }
    return bytes;
  }

  /// Removes [path] from cache (e.g. after image removed from list).
  void remove(String path) {
    _cache.remove(path);
    _order.remove(path);
  }

  /// Clears the cache.
  void clear() {
    _cache.clear();
    _order.clear();
  }
}
