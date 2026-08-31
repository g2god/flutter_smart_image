import 'package:flutter/foundation.dart';

/// Progress information during image download or reading.
@immutable
class SmartImageProgress {
  /// The cumulative number of bytes loaded so far.
  final int cumulativeBytesLoaded;

  /// The expected total number of bytes, or null if the server did not provide a Content-Length header.
  final int? expectedTotalBytes;

  const SmartImageProgress({
    required this.cumulativeBytesLoaded,
    this.expectedTotalBytes,
  });

  /// Progress as a decimal value from 0.0 to 1.0, or null if [expectedTotalBytes] is unknown or <= 0.
  double? get progress {
    if (expectedTotalBytes != null && expectedTotalBytes! > 0) {
      final val = cumulativeBytesLoaded / expectedTotalBytes!;
      return val.clamp(0.0, 1.0);
    }
    return null;
  }

  /// Formatted percentage string (e.g. "45%" or null if indeterminate).
  String? get percentageText {
    final p = progress;
    if (p == null) return null;
    return '${(p * 100).toStringAsFixed(0)}%';
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SmartImageProgress &&
          runtimeType == other.runtimeType &&
          cumulativeBytesLoaded == other.cumulativeBytesLoaded &&
          expectedTotalBytes == other.expectedTotalBytes;

  @override
  int get hashCode => Object.hash(cumulativeBytesLoaded, expectedTotalBytes);

  @override
  String toString() =>
      'SmartImageProgress(loaded: $cumulativeBytesLoaded, total: $expectedTotalBytes, progress: $progress)';
}
