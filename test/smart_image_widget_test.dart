import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter_smart_image/flutter_smart_image.dart';
import 'package:flutter_test/flutter_test.dart';

Future<Uint8List> createTestImageBytes({int width = 10, int height = 10}) async {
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
  group('SmartImage Widget Tests', () {
    testWidgets('renders memory image successfully', (tester) async {
      final bytes = await createTestImageBytes();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SmartImage.memory(
              bytes,
              width: 100,
              height: 100,
            ),
          ),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(RawImage), findsOneWidget);
    });

    testWidgets('renders custom placeholder builder initially', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SmartImage.network(
              'https://example.com/unresolved.png',
              placeholderBuilder: (context) => const Text('Custom Placeholder'),
            ),
          ),
        ),
      );

      await tester.pump();
      expect(find.text('Custom Placeholder'), findsOneWidget);
    });

    testWidgets('applies circular shape with ClipOval', (tester) async {
      final bytes = await createTestImageBytes();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SmartImage.memory(
              bytes,
              shape: SmartImageShape.circle,
              width: 80,
              height: 80,
            ),
          ),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(ClipOval), findsOneWidget);
      expect(find.byType(RawImage), findsOneWidget);
    });

    testWidgets('applies border radius with ClipRRect', (tester) async {
      final bytes = await createTestImageBytes();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SmartImage.memory(
              bytes,
              borderRadius: BorderRadius.circular(16),
              width: 120,
              height: 120,
            ),
          ),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(ClipRRect), findsOneWidget);
      expect(find.byType(RawImage), findsOneWidget);
    });

    testWidgets('renders semantics label for accessibility', (tester) async {
      final bytes = await createTestImageBytes();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SmartImage.memory(
              bytes,
              semanticLabel: 'Test avatar image',
            ),
          ),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.bySemanticsLabel('Test avatar image'), findsOneWidget);
    });

    testWidgets('custom error builder renders and triggers retry callback on asset failure', (tester) async {
      int retryCount = 0;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SmartImage.asset(
              'non_existent_asset.png',
              errorBuilder: (context, error, retry) {
                return ElevatedButton(
                  onPressed: () {
                    retryCount++;
                    retry();
                  },
                  child: const Text('Try Again'),
                );
              },
            ),
          ),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('Try Again'), findsOneWidget);

      await tester.tap(find.text('Try Again'));
      await tester.pump();
      expect(retryCount, equals(1));
    });
  });
}
