import 'dart:typed_data';

import 'package:image/image.dart' as img;

/// Small generated house picture (valid JPEG) used when a listing has no real
/// photo. Different [variant]s change the sky and wall colors.
class PlaceholderPhoto {
  static const _skies = [
    [0xBFE3F2, 0xEAF6FB],
    [0xF9D9A8, 0xFDEFD6],
    [0xCDE8D6, 0xEDF7F0],
    [0xD7D9F2, 0xF1F2FB],
  ];
  static const _walls = [0xF2E9D8, 0xE8D3B0, 0xFFFFFF, 0xDDE7DF];
  static const _roofs = [0x174C3C, 0x8C3B2E, 0x3B5B7A, 0x6B5B3A];

  static Uint8List jpeg({int variant = 0, int width = 320, int height = 213}) {
    final v = variant % 4;
    final image = img.Image(width: width, height: height);
    final sky = _skies[v];
    for (var y = 0; y < height; y++) {
      final t = y / height;
      final c = [
        for (var i = 0; i < 3; i++)
          ((sky[0] >> (16 - 8 * i) & 255) * (1 - t) +
                  (sky[1] >> (16 - 8 * i) & 255) * t)
              .round(),
      ];
      img.drawLine(
        image,
        x1: 0,
        y1: y,
        x2: width - 1,
        y2: y,
        color: img.ColorRgb8(c[0], c[1], c[2]),
      );
    }
    img.ColorRgb8 rgb(int hex) =>
        img.ColorRgb8(hex >> 16 & 255, hex >> 8 & 255, hex & 255);
    final groundY = (height * 0.78).round();
    img.fillRect(
      image,
      x1: 0,
      y1: groundY,
      x2: width,
      y2: height,
      color: img.ColorRgb8(96, 150, 110),
    );
    final w = (width * 0.5).round(), x0 = (width - w) ~/ 2;
    final top = (height * 0.38).round();
    img.fillRect(
      image,
      x1: x0,
      y1: top,
      x2: x0 + w,
      y2: groundY,
      color: rgb(_walls[v]),
    );
    img.fillPolygon(
      image,
      vertices: [
        img.Point(x0 - 14, top),
        img.Point(x0 + w / 2, top - height * 0.22),
        img.Point(x0 + w + 14, top),
      ],
      color: rgb(_roofs[v]),
    );
    img.fillRect(
      image,
      x1: x0 + w ~/ 2 - 11,
      y1: groundY - 44,
      x2: x0 + w ~/ 2 + 11,
      y2: groundY,
      color: rgb(_roofs[v]),
    );
    for (final dx in [x0 + 18, x0 + w - 18 - 30]) {
      img.fillRect(
        image,
        x1: dx,
        y1: top + 22,
        x2: dx + 30,
        y2: top + 52,
        color: img.ColorRgb8(150, 200, 225),
      );
    }
    return Uint8List.fromList(img.encodeJpg(image, quality: 72));
  }
}
