import 'dart:convert';
import 'package:crypto/crypto.dart';

/// Utilities for generating deterministic, collision-resistant, and secure cache keys.
class CacheKey {
  CacheKey._();

  /// Generates a safe SHA-256 cache key for a given [url] and optional [headers].
  ///
  /// If [headers] contains sensitive auth headers (e.g. `Authorization`),
  /// the key incorporates an authentication digest to ensure User A's private
  /// resource is isolated from User B or unauthenticated requests.
  static String generate(
    String url, {
    Map<String, String>? headers,
    int? cacheWidth,
    int? cacheHeight,
  }) {
    final buffer = StringBuffer(url.trim());

    if (headers != null && headers.isNotEmpty) {
      // Sort keys for deterministic hashing
      final sortedKeys = headers.keys.toList()..sort();
      for (final k in sortedKeys) {
        final lower = k.toLowerCase();
        // Include authorization or cookies in cache key differentiation
        if (lower == 'authorization' || lower == 'cookie' || lower == 'x-auth-token') {
          buffer.write('|$k:${headers[k]}');
        }
      }
    }

    if (cacheWidth != null || cacheHeight != null) {
      buffer.write('|dim:${cacheWidth ?? 0}x${cacheHeight ?? 0}');
    }

    final bytes = utf8.encode(buffer.toString());
    final digest = sha256.convert(bytes);
    return digest.toString();
  }

  /// Determines whether request headers indicate an authenticated/private resource.
  static bool hasAuthHeaders(Map<String, String>? headers) {
    if (headers == null || headers.isEmpty) return false;
    for (final k in headers.keys) {
      final lower = k.toLowerCase();
      if (lower == 'authorization' || lower == 'cookie' || lower == 'x-auth-token') {
        return true;
      }
    }
    return false;
  }
}
