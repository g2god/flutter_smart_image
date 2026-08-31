import 'package:flutter/widgets.dart';
import 'smart_image_progress.dart';

/// The discrete status of an image loading operation.
enum ImageLoadStatus {
  /// Waiting to initiate loading.
  idle,

  /// Loading or downloading the image data.
  loading,

  /// Image has successfully resolved and decoded.
  success,

  /// Image loading failed.
  error,
}

/// The state of an image load request.
@immutable
class SmartImageState {
  final ImageLoadStatus status;
  final ImageInfo? imageInfo;
  final SmartImageProgress? progress;
  final Object? error;
  final StackTrace? stackTrace;
  final bool fromMemoryCache;
  final bool fromDiskCache;

  const SmartImageState._({
    required this.status,
    this.imageInfo,
    this.progress,
    this.error,
    this.stackTrace,
    this.fromMemoryCache = false,
    this.fromDiskCache = false,
  });

  const SmartImageState.idle() : this._(status: ImageLoadStatus.idle);

  const SmartImageState.loading({
    SmartImageProgress? progress,
  }) : this._(
          status: ImageLoadStatus.loading,
          progress: progress,
        );

  const SmartImageState.success({
    required ImageInfo imageInfo,
    bool fromMemoryCache = false,
    bool fromDiskCache = false,
  }) : this._(
          status: ImageLoadStatus.success,
          imageInfo: imageInfo,
          fromMemoryCache: fromMemoryCache,
          fromDiskCache: fromDiskCache,
        );

  const SmartImageState.error({
    required Object error,
    StackTrace? stackTrace,
  }) : this._(
          status: ImageLoadStatus.error,
          error: error,
          stackTrace: stackTrace,
        );

  bool get isIdle => status == ImageLoadStatus.idle;
  bool get isLoading => status == ImageLoadStatus.loading;
  bool get isSuccess => status == ImageLoadStatus.success;
  bool get isError => status == ImageLoadStatus.error;

  @override
  String toString() => 'SmartImageState(status: $status, error: $error)';
}
