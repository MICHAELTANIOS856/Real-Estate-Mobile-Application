import 'dart:convert';

import '../models/property.dart';
import 'demo_properties.dart';
import 'placeholder_photo.dart';

/// Built-in sample listings for consumers. Not stored in Firebase, so no
/// project access is needed. Marked as samples and never mixed into real data.
class SampleListings {
  static const idPrefix = 'sample_';
  static List<Property>? _cache;

  static List<Property> get all => _cache ??= _build();

  static List<Property> _build() {
    var i = 0;
    return [
      for (final f in DemoProperties.fixtures)
        () {
          final photo =
              'data:image/jpeg;base64,${base64Encode(PlaceholderPhoto.jpeg(variant: i++))}';
          return Property(
            id: '$idPrefix${f['key']}',
            title: f['title'] as String,
            type: f['type'] as String,
            location: f['location'] as String,
            governorate: f['governorate'] as String,
            mode: f['mode'] == 'sale' ? ListingMode.sale : ListingMode.rent,
            price: f['price'] as int,
            bedrooms: f['bedrooms'] as int,
            bathrooms: f['bathrooms'] as int,
            area: f['area'] as int,
            imageUrl: photo,
            imageUrls: [photo],
            lastConfirmed: 'اليوم',
            description: 'عقار بموقع مميز وتشطيب جيد وقريب من الخدمات. اطلب معاينة وسيتم التواصل معك لتأكيد الموعد.',
            isSample: true,
            createdAt: DateTime.now(),
          );
        }(),
    ];
  }
}
