import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import '../models/smart_image_progress.dart';

/// A token allowing graceful cancellation of an active network operation.
class CancellationToken {
  bool _isCancelled = false;
  final List<void Function()> _listeners = [];

  bool get isCancelled => _isCancelled;

  void cancel() {
    if (_isCancelled) return;
    _isCancelled = true;
    for (final listener in List.of(_listeners)) {
      listener();
    }
    _listeners.clear();
  }

  void onCancel(void Function() listener) {
    if (_isCancelled) {
      listener();
    } else {
      _listeners.add(listener);
    }
  }
}

/// Result returned from network fetching, including bytes and response headers.
class NetworkFetchResult {
  final Uint8List bytes;
  final int statusCode;
  final String? etag;
  final String? lastModified;
  final bool isNotModified;

  const NetworkFetchResult({
    required this.bytes,
    required this.statusCode,
    this.etag,
    this.lastModified,
    this.isNotModified = false,
  });
}

/// Robust network image loader with streaming progress, timeouts, redirects, and cancellation.
class NetworkImageLoader {
  final HttpClient? _customHttpClient;

  NetworkImageLoader({HttpClient? httpClient}) : _customHttpClient = httpClient;

  HttpClient _createHttpClient() {
    if (_customHttpClient != null) return _customHttpClient;
    final client = HttpClient();
    client.autoUncompress = true;
    client.connectionTimeout = const Duration(seconds: 15);
    return client;
  }

  /// Downloads an image from [url] with streaming progress reporting.
  Future<NetworkFetchResult> fetch({
    required String url,
    Map<String, String>? headers,
    Duration timeout = const Duration(seconds: 15),
    CancellationToken? cancellationToken,
    String? ifNoneMatch,
    String? ifModifiedSince,
    void Function(SmartImageProgress progress)? onProgress,
  }) async {
    if (cancellationToken?.isCancelled == true) {
      throw const FormatException('Network fetch was cancelled before initiation.');
    }

    final uri = Uri.parse(url);
    final client = _createHttpClient();
    HttpClientRequest? activeRequest;

    void cancelSubscription() {
      try {
        activeRequest?.abort();
      } catch (_) {}
    }

    if (cancellationToken != null) {
      cancellationToken.onCancel(cancelSubscription);
    }

    try {
      final requestFuture = client.getUrl(uri);
      final request = await requestFuture.timeout(
        timeout,
        onTimeout: () => throw TimeoutException('Connection timed out to $uri'),
      );
      activeRequest = request;

      // Apply headers
      if (headers != null) {
        headers.forEach((key, value) {
          request.headers.set(key, value);
        });
      }

      // Revalidation headers
      if (ifNoneMatch != null && ifNoneMatch.isNotEmpty) {
        request.headers.set(HttpHeaders.ifNoneMatchHeader, ifNoneMatch);
      }
      if (ifModifiedSince != null && ifModifiedSince.isNotEmpty) {
        request.headers.set(HttpHeaders.ifModifiedSinceHeader, ifModifiedSince);
      }

      final response = await request.close().timeout(
        timeout,
        onTimeout: () => throw TimeoutException('Response timed out from $uri'),
      );

      if (cancellationToken?.isCancelled == true) {
        throw const FormatException('Network fetch was cancelled.');
      }

      // 304 Not Modified
      if (response.statusCode == HttpStatus.notModified) {
        return NetworkFetchResult(
          bytes: Uint8List(0),
          statusCode: HttpStatus.notModified,
          etag: response.headers.value(HttpHeaders.etagHeader) ?? ifNoneMatch,
          lastModified: response.headers.value(HttpHeaders.lastModifiedHeader) ?? ifModifiedSince,
          isNotModified: true,
        );
      }

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw HttpException(
          'HTTP ${response.statusCode}: Failed to load image from $uri',
          uri: uri,
        );
      }

      final contentLength = response.contentLength > 0 ? response.contentLength : null;
      final etag = response.headers.value(HttpHeaders.etagHeader);
      final lastModified = response.headers.value(HttpHeaders.lastModifiedHeader);

      final builder = BytesBuilder(copy: false);
      int loaded = 0;

      await for (final chunk in response) {
        if (cancellationToken?.isCancelled == true) {
          throw const FormatException('Network fetch was cancelled during download.');
        }
        builder.add(chunk);
        loaded += chunk.length;

        if (onProgress != null) {
          onProgress(SmartImageProgress(
            cumulativeBytesLoaded: loaded,
            expectedTotalBytes: contentLength,
          ));
        }
      }

      final bytes = builder.takeBytes();
      return NetworkFetchResult(
        bytes: bytes,
        statusCode: response.statusCode,
        etag: etag,
        lastModified: lastModified,
        isNotModified: false,
      );
    } finally {
      if (_customHttpClient == null) {
        client.close(force: true);
      }
    }
  }
}
