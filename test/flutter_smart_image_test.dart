import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/widgets.dart';
import 'package:flutter_smart_image/flutter_smart_image.dart';
import 'package:flutter_test/flutter_test.dart';

Future<Uint8List> createTestImageBytes({int width = 1, int height = 1}) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  final paint = Paint()..color = const Color(0xFF00FF00);
  canvas.drawRect(Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()), paint);
  final picture = recorder.endRecording();
  final image = await picture.toImage(width, height);
  final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
  return byteData!.buffer.asUint8List();
}

void main() {
  test('SmartImage exports and global config', () {
    expect(SmartImageConfig.instance, isNotNull);
    expect(SmartImageConfig.instance.maxMemoryCacheBytes, equals(100 * 1024 * 1024));
    expect(SmartImageConfig.instance.defaultRetryCount, equals(2));
  });

  test('ImageUtils decodes PNG bytes', () async {
    final bytes = await createTestImageBytes();
    final info = await ImageUtils.decodeBytes(bytes);
    expect(info.image.width, equals(1));
    expect(info.image.height, equals(1));
    info.dispose();
  });
}
