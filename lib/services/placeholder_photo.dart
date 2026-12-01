import 'dart:convert';
import 'dart:typed_data';

import 'placeholder_photo_data.dart';

/// Precomputed house pictures (valid JPEGs). Nothing is drawn or encoded at
/// runtime, so opening the feed stays cheap.
class PlaceholderPhoto {
  static final List<Uint8List> _bytes = List.filled(
    placeholderPhotoBase64.length,
    Uint8List(0),
  );

  static int get variants => placeholderPhotoBase64.length;

  static Uint8List jpeg({int variant = 0}) {
    final i = variant % variants;
    if (_bytes[i].isEmpty) _bytes[i] = base64Decode(placeholderPhotoBase64[i]);
    return _bytes[i];
  }

  /// Ready-made data URI for [variant], no decoding or encoding needed.
  static String dataUri(int variant) =>
      'data:image/jpeg;base64,${placeholderPhotoBase64[variant % variants]}';
}
