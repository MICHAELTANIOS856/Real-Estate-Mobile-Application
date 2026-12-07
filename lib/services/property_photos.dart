import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;

/// Small, bounded Firestore photos for the Spark demo, not original storage.
///
/// Firestore allows 1 MiB per document, so the whole listing (four photos plus
/// its fields) has to stay well under that. Each photo is capped at 80 KiB and
/// 720 px, which keeps the document around 320 KiB and still looks sharp on a
/// phone. Photos are prepared off the main thread, once per picked file.
class PropertyPhotos {
  PropertyPhotos._();
  static const maxCount = 4;
  static const maxBytes = 80 * 1024;
  static const maxDimension = 720;
  static const maxInputBytes = 10 * 1024 * 1024;
  static const maxInputPixels = 24000000;

  /// First JPEG quality tried. A 720 px photo at this quality usually fits.
  static const startQuality = 70;
  static const _retryQuality = 64;

  static void validate(List<Uint8List> photos) {
    if (photos.isEmpty || photos.length > maxCount) {
      throw ArgumentError('Choose one to four photos');
    }
    for (final photo in photos) {
      if (photo.isEmpty || photo.length > maxBytes) {
        throw ArgumentError('Photo exceeds the Firestore demo limit');
      }
    }
  }

  /// Compresses every input and keeps going when one of them is unusable, so a
  /// single bad photo never throws away the whole listing.
  static Future<PhotoBatch> prepareAll(
    List<Uint8List> inputs, {
    void Function(int done, int total)? onProgress,
  }) async {
    final results = <PreparedPhoto>[];
    for (var i = 0; i < inputs.length; i++) {
      try {
        results.add(PreparedPhoto(i, await compress(inputs[i])));
      } on FormatException catch (error) {
        results.add(PreparedPhoto(i, null, error.message));
      } catch (_) {
        results.add(PreparedPhoto(i, null, 'تعذر تجهيز الصورة'));
      }
      onProgress?.call(i + 1, inputs.length);
    }
    return PhotoBatch(results);
  }

  static Future<Uint8List> compress(Uint8List bytes) =>
      compute(compressSync, bytes);

  static Uint8List compressSync(Uint8List bytes) {
    if (bytes.isEmpty || bytes.length > maxInputBytes) {
      throw const FormatException('اختر صورة أصغر من 10 ميجابايت');
    }
    final decoder = img.findDecoderForData(bytes);
    final info = decoder?.startDecode(bytes);
    if (info == null ||
        info.width <= 0 ||
        info.height <= 0 ||
        info.width * info.height > maxInputPixels) {
      throw const FormatException(
        'الصورة غير مدعومة أو أبعادها كبيرة جدًا. اختر JPEG أو PNG',
      );
    }
    final decoded = decoder!.decodeFrame(0);
    if (decoded == null) {
      throw const FormatException('تعذر قراءة الصورة، اختر JPEG أو PNG');
    }
    var image = img.bakeOrientation(decoded);
    // Preserve pixel orientation, not camera location or other EXIF metadata.
    image.exif = img.ExifData();
    image.iccProfile = null;
    if (image.width > maxDimension || image.height > maxDimension) {
      image = img.copyResize(
        image,
        width: image.width >= image.height ? maxDimension : null,
        height: image.height > image.width ? maxDimension : null,
        interpolation: img.Interpolation.average,
      );
    }
    var quality = startQuality;
    var result = img.encodeJpg(image, quality: quality);
    // Usually one encode is enough; shrink by the measured ratio when it is not,
    // instead of re-encoding at every quality step.
    for (var attempt = 0; result.length > maxBytes && attempt < 3; attempt++) {
      final ratio = math.sqrt(maxBytes / result.length) * 0.92;
      final width = math.max(240, (image.width * ratio).round());
      final height = math.max(180, (image.height * ratio).round());
      image = img.copyResize(
        image,
        width: width,
        height: height,
        interpolation: img.Interpolation.average,
      );
      quality = _retryQuality;
      result = img.encodeJpg(image, quality: quality);
    }
    if (result.length > maxBytes) {
      throw const FormatException('تعذر تصغير الصورة للحجم المسموح');
    }
    return result;
  }
}

/// One input photo after compression: [bytes] is null when it was unusable.
class PreparedPhoto {
  const PreparedPhoto(this.index, this.bytes, [this.error]);
  final int index;
  final Uint8List? bytes;
  final String? error;

  bool get ok => bytes != null;
}

/// The outcome of preparing a batch of picked photos.
class PhotoBatch {
  const PhotoBatch(this.results);
  final List<PreparedPhoto> results;

  List<Uint8List> get photos =>
      results.where((result) => result.ok).map((r) => r.bytes!).toList();

  int get skipped => results.where((result) => !result.ok).length;

  String? get firstError {
    for (final result in results) {
      if (!result.ok && result.error != null) return result.error;
    }
    return null;
  }
}
