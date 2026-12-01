import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:real_estate_app/screens/property_details_page.dart';
import 'package:real_estate_app/config/app_flags.dart';
import 'package:real_estate_app/main.dart';
import 'package:real_estate_app/models/property.dart';
import 'package:real_estate_app/services/placeholder_photo.dart';
import 'package:real_estate_app/services/sample_listings.dart';

void main() {
  perfTests();
  test('samples are marked, distinct, varied and not Firestore ids', () {
    final all = SampleListings.all;
    expect(all, hasLength(8));
    expect(all.every((p) => p.isSample), isTrue);
    expect(
      all.any(
        (p) => p.title.contains('تجريبي') || p.description.contains('تجريبي'),
      ),
      isFalse,
    );
    expect(all.map((p) => p.id).toSet(), hasLength(8));
    expect(all.every((p) => p.id.startsWith(SampleListings.idPrefix)), isTrue);
    expect(all.map((p) => p.mode).toSet(), {
      ListingMode.rent,
      ListingMode.sale,
    });
    expect(all.every((p) => p.imageUrl.startsWith('data:image/jpeg')), isTrue);
  });
  test('samples filter like real listings and real ones are not samples', () {
    final res = filterAvailableProperties(
      SampleListings.all,
      selectedMode: ListingMode.sale,
      selectedGovernorate: 'الأقصر',
      searchText: '',
    );
    expect(res, hasLength(1));
    expect(
      const Property(
        id: 'x',
        title: 't',
        type: 'شقة',
        location: 'l',
        governorate: 'g',
        mode: ListingMode.rent,
        price: 1,
        bedrooms: 1,
        bathrooms: 1,
        area: 1,
        imageUrl: '',
        lastConfirmed: '',
      ).isSample,
      isFalse,
    );
  });
  test('test-build flags are on', () {
    expect(kAlwaysStartSignedOut, isTrue);
    expect(kShowSampleListings, isTrue);
  });
  testWidgets('every sample photo is a valid decodable JPEG', (tester) async {
    for (final p in SampleListings.all) {
      final bytes = base64Decode(p.imageUrl.substring(23));
      expect(bytes.length, inInclusiveRange(2000, 100000));
      expect(bytes.sublist(0, 2), [0xFF, 0xD8]);
      final frame = (await tester.runAsync(
        () async => (await ui.instantiateImageCodec(bytes)).getNextFrame(),
      ))!;
      expect(frame.image.width, 320);
      expect(frame.image.height, 213);
    }
  });
  testWidgets('sample listing details offer a visit request button', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: PropertyDetailsPage(property: SampleListings.all.first),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('طلب معاينة'), findsOneWidget);
    expect(find.textContaining('تجريبي'), findsNothing);
  });
}

void perfTests() {
  test('building all samples is cheap (no runtime image encoding)', () {
    final sw = Stopwatch()..start();
    final all = SampleListings.all;
    expect(all, hasLength(8));
    expect(sw.elapsedMilliseconds, lessThan(100));
    // Second access is cached and returns the very same list.
    expect(identical(all, SampleListings.all), isTrue);
  });
  test('placeholder photos are precomputed valid JPEG bytes', () {
    for (var v = 0; v < PlaceholderPhoto.variants; v++) {
      final b = PlaceholderPhoto.jpeg(variant: v);
      expect(b.sublist(0, 2), [0xFF, 0xD8]);
      expect(identical(b, PlaceholderPhoto.jpeg(variant: v)), isTrue);
    }
  });
}
