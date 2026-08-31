import 'dart:async';
import 'package:flutter/widgets.dart';
import '../loading/image_loader.dart';
import '../loading/network_image_loader.dart';
import '../models/smart_image_cache_policy.dart';
import '../models/smart_image_source.dart';
import '../models/smart_image_state.dart';
import '../retry/retry_policy.dart';
import '../utils/image_utils.dart';

/// State management controller for [SmartImage], ensuring strict race-condition safety,
/// cancellation, progressive thumbnail-to-full resolution loading, and memory optimization.
class SmartImageController extends ChangeNotifier {
  final ImageLoader _loader;

  SmartImageSource source;
  SmartImageSource? placeholderSource;
  SmartImageCachePolicy cachePolicy;
  RetryPolicy retryPolicy;
  Duration timeout;
  int? cacheWidth;
  int? cacheHeight;
  bool keepPreviousImage;

  int _generation = 0;
  bool _isDisposed = false;
  CancellationToken? _activeCancellationToken;

  SmartImageState _state = const SmartImageState.idle();
  ImageInfo? _previousImageInfo;
  ImageInfo? _thumbnailImageInfo;

  SmartImageController({
    required this.source,
    this.placeholderSource,
    this.cachePolicy = SmartImageCachePolicy.cacheFirst,
    this.retryPolicy = const RetryPolicy(),
    this.timeout = const Duration(seconds: 15),
    this.cacheWidth,
    this.cacheHeight,
    this.keepPreviousImage = false,
    ImageLoader? loader,
  }) : _loader = loader ?? ImageLoader.instance;

  SmartImageState get state => _state;
  ImageInfo? get previousImageInfo => _previousImageInfo;
  ImageInfo? get thumbnailImageInfo => _thumbnailImageInfo;
  bool get isDisposed => _isDisposed;

  /// Updates configuration and triggers reload if the source or key parameters changed.
  void update({
    required SmartImageSource source,
    SmartImageSource? placeholderSource,
    required SmartImageCachePolicy cachePolicy,
    required RetryPolicy retryPolicy,
    required Duration timeout,
    int? cacheWidth,
    int? cacheHeight,
    required bool keepPreviousImage,
  }) {
    final sourceChanged = this.source != source;
    final placeholderChanged = this.placeholderSource != placeholderSource;
    final dimChanged = this.cacheWidth != cacheWidth || this.cacheHeight != cacheHeight;
    final policyChanged = this.cachePolicy != cachePolicy;

    this.source = source;
    this.placeholderSource = placeholderSource;
    this.cachePolicy = cachePolicy;
    this.retryPolicy = retryPolicy;
    this.timeout = timeout;
    this.cacheWidth = cacheWidth;
    this.cacheHeight = cacheHeight;
    this.keepPreviousImage = keepPreviousImage;

    if (sourceChanged || placeholderChanged || dimChanged || policyChanged) {
      if (this.keepPreviousImage && _state.isSuccess && _state.imageInfo != null) {
        _previousImageInfo = _state.imageInfo;
      } else {
        _previousImageInfo = null;
      }
      load();
    }
  }

  /// Initiates image loading with race-condition prevention and cancellation.
  void load() {
    if (_isDisposed) return;

    final currentGen = ++_generation;
    _activeCancellationToken?.cancel();
    _activeCancellationToken = CancellationToken();

    _state = const SmartImageState.loading();
    notifyListeners();

    // If there is a thumbnail/placeholder source, load it in parallel
    if (placeholderSource != null) {
      _loadThumbnail(placeholderSource!, currentGen);
    }

    _loadPrimarySource(source, currentGen, _activeCancellationToken!);
  }

  /// Retries loading the current source.
  void retry() {
    load();
  }

  Future<void> _loadThumbnail(SmartImageSource source, int generation) async {
    try {
      final result = await _loader.loadBytes(
        source: source,
        cachePolicy: SmartImageCachePolicy.cacheFirst,
        timeout: timeout,
        cacheWidth: cacheWidth,
        cacheHeight: cacheHeight,
      );

      if (_isDisposed || generation != _generation) return;

      final info = await ImageUtils.decodeBytes(
        result.bytes,
        targetWidth: cacheWidth,
        targetHeight: cacheHeight,
      );

      if (_isDisposed || generation != _generation) {
        info.dispose();
        return;
      }

      _thumbnailImageInfo = info;
      notifyListeners();
    } catch (_) {
      // Thumbnail failure is non-fatal; the main image will still proceed.
    }
  }

  Future<void> _loadPrimarySource(
    SmartImageSource source,
    int generation,
    CancellationToken token,
  ) async {
    try {
      final result = await _loader.loadBytes(
        source: source,
        cachePolicy: cachePolicy,
        retryPolicy: retryPolicy,
        timeout: timeout,
        cancellationToken: token,
        cacheWidth: cacheWidth,
        cacheHeight: cacheHeight,
        onProgress: (progress) {
          if (_isDisposed || generation != _generation) return;
          _state = SmartImageState.loading(progress: progress);
          notifyListeners();
        },
      );

      if (_isDisposed || generation != _generation) return;

      final imageInfo = await ImageUtils.decodeBytes(
        result.bytes,
        targetWidth: cacheWidth,
        targetHeight: cacheHeight,
      );

      if (_isDisposed || generation != _generation) {
        imageInfo.dispose();
        return;
      }

      _previousImageInfo = null; // Clean up old image reference
      _state = SmartImageState.success(
        imageInfo: imageInfo,
        fromMemoryCache: result.fromMemoryCache,
        fromDiskCache: result.fromDiskCache,
      );
      notifyListeners();
    } catch (error, stackTrace) {
      if (_isDisposed || generation != _generation) return;

      _state = SmartImageState.error(
        error: error,
        stackTrace: stackTrace,
      );
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    _activeCancellationToken?.cancel();
    _previousImageInfo = null;
    _thumbnailImageInfo = null;
    super.dispose();
  }
}
