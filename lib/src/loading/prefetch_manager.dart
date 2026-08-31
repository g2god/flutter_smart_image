import 'dart:async';
import 'package:flutter/widgets.dart';
import '../models/smart_image_source.dart';
import 'image_loader.dart';

/// Concurrency-controlled prefetching queue for ahead-of-time image caching.
class PrefetchManager {
  final int maxConcurrent;
  final ImageLoader _loader;
  int _activeJobs = 0;
  final List<void Function()> _queue = [];

  PrefetchManager({
    this.maxConcurrent = 4,
    ImageLoader? loader,
  }) : _loader = loader ?? ImageLoader.instance;

  static final PrefetchManager instance = PrefetchManager();

  /// Prefetches a list of URLs with concurrency control.
  Future<void> prefetchUrls(
    List<String> urls, {
    Map<String, String>? headers,
    int? cacheWidth,
    int? cacheHeight,
  }) async {
    final futures = urls.map((url) => prefetchUrl(
          url,
          headers: headers,
          cacheWidth: cacheWidth,
          cacheHeight: cacheHeight,
        ));
    await Future.wait(futures);
  }

  /// Prefetches a single URL with concurrency control.
  Future<void> prefetchUrl(
    String url, {
    Map<String, String>? headers,
    int? cacheWidth,
    int? cacheHeight,
  }) {
    final completer = Completer<void>();

    void execute() async {
      _activeJobs++;
      try {
        await _loader.loadBytes(
          source: NetworkImageSource(url: url, headers: headers),
          cacheWidth: cacheWidth,
          cacheHeight: cacheHeight,
        );
        if (!completer.isCompleted) completer.complete();
      } catch (e) {
        if (!completer.isCompleted) completer.completeError(e);
      } finally {
        _activeJobs--;
        _pump();
      }
    }

    if (_activeJobs < maxConcurrent) {
      execute();
    } else {
      _queue.add(execute);
    }

    return completer.future;
  }

  /// Prefetches and pre-caches image with [BuildContext].
  Future<void> prefetchWithContext(
    BuildContext context,
    List<String> urls, {
    Map<String, String>? headers,
    int? cacheWidth,
    int? cacheHeight,
  }) async {
    await prefetchUrls(
      urls,
      headers: headers,
      cacheWidth: cacheWidth,
      cacheHeight: cacheHeight,
    );
  }

  void _pump() {
    while (_activeJobs < maxConcurrent && _queue.isNotEmpty) {
      final next = _queue.removeAt(0);
      next();
    }
  }
}
