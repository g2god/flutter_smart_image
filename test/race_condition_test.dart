import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter_smart_image/flutter_smart_image.dart';
import 'package:flutter_test/flutter_test.dart';

Future<Uint8List> createTestImageBytes({int width = 10, int height = 10, Color color = const Color(0xFF00FF00)}) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  final paint = Paint()..color = color;
  canvas.drawRect(Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()), paint);
  final picture = recorder.endRecording();
  final image = await picture.toImage(width, height);
  final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
  return byteData!.buffer.asUint8List();
}

class _TestRapidChangeWidget extends StatefulWidget {
  final ValueNotifier<Uint8List> bytesNotifier;
  final bool keepPreviousImage;

  const _TestRapidChangeWidget({
    required this.bytesNotifier,
    this.keepPreviousImage = false,
  });

  @override
  State<_TestRapidChangeWidget> createState() => _TestRapidChangeWidgetState();
}

class _TestRapidChangeWidgetState extends State<_TestRapidChangeWidget> {
  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Uint8List>(
      valueListenable: widget.bytesNotifier,
      builder: (context, bytes, _) {
        return SmartImage.memory(
          bytes,
          keepPreviousImage: widget.keepPreviousImage,
        );
      },
    );
  }
}

void main() {
  group('Race Condition & Lifecycle Tests', () {
    testWidgets('disposing widget during active load does not throw exception', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SmartImage.network('https://example.com/slow.jpg'),
          ),
        ),
      );

      // Pump 1 frame to start the request
      await tester.pump();

      // Instantly unmount by replacing tree
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Text('Unmounted'),
          ),
        ),
      );

      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Unmounted'), findsOneWidget);
    });

    testWidgets('rapid image source changes resolve to latest source cleanly', (tester) async {
      final img1 = await createTestImageBytes(color: Colors.red);
      final img2 = await createTestImageBytes(color: Colors.blue);
      final notifier = ValueNotifier<Uint8List>(img1);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: _TestRapidChangeWidget(bytesNotifier: notifier),
          ),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(RawImage), findsOneWidget);

      // Change source rapidly
      notifier.value = img2;
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.byType(RawImage), findsOneWidget);
    });

    testWidgets('keepPreviousImage retains old image while updating', (tester) async {
      final img1 = await createTestImageBytes(color: Colors.red);
      final img2 = await createTestImageBytes(color: Colors.blue);
      final notifier = ValueNotifier<Uint8List>(img1);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: _TestRapidChangeWidget(
              bytesNotifier: notifier,
              keepPreviousImage: true,
            ),
          ),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(RawImage), findsOneWidget);

      // Trigger update
      notifier.value = img2;
      await tester.pump(); // Start load

      // With keepPreviousImage: true, previous image is retained
      expect(find.byType(RawImage), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(RawImage), findsOneWidget);
    });
  });
}
