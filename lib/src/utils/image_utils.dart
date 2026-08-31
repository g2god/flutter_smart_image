import 'dart:async';
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// Utilities for decoding and optimizing raw image bytes.
class ImageUtils {
  ImageUtils._();

  /// Decodes raw [bytes] into a Flutter [ImageInfo], applying target decode constraints
  /// [targetWidth] and [targetHeight] to optimize memory footprint.
  static Future<ImageInfo> decodeBytes(
    Uint8List bytes, {
    int? targetWidth,
    int? targetHeight,
    double scale = 1.0,
  }) async {
    final codec = await ui.instantiateImageCodec(
      bytes,
      targetWidth: targetWidth,
      targetHeight: targetHeight,
    );
    final frame = await codec.getNextFrame();
    return ImageInfo(
      image: frame.image,
      scale: scale,
    );
  }
}
