import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:real_estate_app/models/property.dart';
import 'package:real_estate_app/services/property_photos.dart';
import 'package:real_estate_app/widgets/property_image.dart';
import 'package:real_estate_app/widgets/upload_progress.dart';

void main() {
  test(
    'large noisy photo becomes a bounded JPEG with preserved aspect ratio',
    () {
      final random = Random(12);
      final input = img.Image(width: 1700, height: 1100);
      for (final pixel in input) {
        pixel.setRgb(
          random.nextInt(256),
          random.nextInt(256),
          random.nextInt(256),
        );
      }
      final bytes = PropertyPhotos.compressSync(img.encodePng(input));
      expect(bytes.length, lessThanOrEqualTo(PropertyPhotos.maxBytes));
      final output = img.decodeJpg(bytes)!;
      expect(output.width, lessThanOrEqualTo(PropertyPhotos.maxDimension));
      expect(output.height, lessThanOrEqualTo(PropertyPhotos.maxDimension));
      expect(PropertyPhotos.maxDimension, 720);
      expect(output.width / output.height, closeTo(1700 / 1100, 0.01));
    },
  );
  test('small image is not upscaled and unsupported data is rejected', () {
    final bytes = img.encodePng(img.Image(width: 100, height: 70));
    final output = img.decodeJpg(PropertyPhotos.compressSync(bytes))!;
    expect(output.width, 100);
    expect(output.height, 70);
    expect(
      () => PropertyPhotos.compressSync(Uint8List.fromList([1, 2, 3])),
      throwsFormatException,
    );
    expect(
      () => PropertyPhotos.compressSync(
        Uint8List(PropertyPhotos.maxInputBytes + 1),
      ),
      throwsFormatException,
    );
  });
  test('a bad photo is skipped and the rest are kept', () async {
    final good = img.encodePng(img.Image(width: 300, height: 200));
    final progress = <int>[];
    final batch = await PropertyPhotos.prepareAll([
      good,
      Uint8List.fromList([1, 2, 3]),
      good,
    ], onProgress: (done, total) => progress.add(done));
    expect(batch.results, hasLength(3));
    expect(batch.photos, hasLength(2));
    expect(batch.skipped, 1);
    expect(batch.results[1].ok, isFalse);
    expect(batch.results[1].index, 1);
    expect(batch.results[2].ok, isTrue);
    expect(batch.firstError, isNotNull);
    expect(progress, [1, 2, 3]);
  });
  test('four photos plus fields stay far below the 1 MiB document limit', () {
    const fieldsBudget = 16 * 1024;
    expect(
      PropertyPhotos.maxCount * PropertyPhotos.maxBytes + fieldsBudget,
      lessThan(1024 * 1024),
    );
    // Each photo also has to pass the Firestore rules cap of 120 KiB.
    expect(PropertyPhotos.maxBytes, lessThan(122880));
  });
  testWidgets('upload progress shows a real percentage', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: UploadProgressCard(
            label: 'جاري تجهيز الصور 2/4',
            fraction: 0.4,
          ),
        ),
      ),
    );
    expect(find.text('جاري تجهيز الصور 2/4'), findsOneWidget);
    expect(find.text('40%'), findsOneWidget);
    expect(
      tester
          .widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator))
          .value,
      0.4,
    );
  });
  test('count and byte caps hold below half the document limit', () {
    final maxPhoto = Uint8List(PropertyPhotos.maxBytes);
    PropertyPhotos.validate(List.filled(4, maxPhoto));
    expect(4 * maxPhoto.length, lessThan(512 * 1024));
    expect(() => PropertyPhotos.validate([]), throwsArgumentError);
    expect(
      () => PropertyPhotos.validate(List.filled(5, maxPhoto)),
      throwsArgumentError,
    );
    expect(
      () => PropertyPhotos.validate([Uint8List(122881)]),
      throwsArgumentError,
    );
    expect(() => PropertyPhotos.validate([Uint8List(0)]), throwsArgumentError);
  });
  test(
    'Firestore blobs become memory image sources and legacy URLs still work',
    () {
      final jpeg = img.encodeJpg(img.Image(width: 12, height: 8));
      final property = Property.fromData('new', {
        'photoBytes': [Blob(jpeg)],
      });
      expect(
        property.photos.single,
        'data:image/jpeg;base64,${base64Encode(jpeg)}',
      );
      final old = Property.fromData('old', {
        'imageUrls': ['https://example.com/a.jpg'],
      });
      expect(old.photos.single, 'https://example.com/a.jpg');
    },
  );
  testWidgets('Firestore JPEG renders without a network image', (tester) async {
    final jpeg = img.encodeJpg(img.Image(width: 12, height: 8));
    await tester.pumpWidget(
      MaterialApp(
        home: PropertyImage('data:image/jpeg;base64,${base64Encode(jpeg)}'),
      ),
    );
    await tester.pumpAndSettle();
    final image = tester.widget<Image>(find.byType(Image)).image;
    expect(image, isA<ResizeImage>());
    expect((image as ResizeImage).imageProvider, isA<MemoryImage>());
    expect(tester.takeException(), isNull);
  });
}
