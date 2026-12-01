import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

/// Supports Firestore demo JPEG data and older remote-image listings.
class PropertyImage extends StatelessWidget {
  const PropertyImage(
    this.source, {
    super.key,
    this.fit,
    this.width,
    this.height,
    this.errorBuilder,
  });
  final String source;
  final BoxFit? fit;
  final double? width;
  final double? height;
  final ImageErrorWidgetBuilder? errorBuilder;

  static final Map<String, Uint8List> _cache = {};
  static Uint8List _decode(String source) {
    // Decode each data URI once, not on every rebuild of the feed.
    if (_cache.length > 64) _cache.clear();
    return _cache.putIfAbsent(source, () => base64Decode(source.substring(23)));
  }

  @override
  Widget build(BuildContext context) {
    if (source.startsWith('data:image/jpeg;base64,')) {
      try {
        return Image.memory(
          _decode(source),
          cacheWidth: 600,
          gaplessPlayback: true,
          fit: fit,
          width: width,
          height: height,
          errorBuilder: errorBuilder,
        );
      } on FormatException catch (error, stack) {
        return errorBuilder?.call(context, error, stack) ??
            const SizedBox.shrink();
      }
    }
    return Image.network(
      source,
      fit: fit,
      width: width,
      height: height,
      errorBuilder: errorBuilder,
    );
  }
}
