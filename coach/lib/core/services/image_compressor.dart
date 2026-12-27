import 'dart:typed_data';

import 'package:flutter_image_compress/flutter_image_compress.dart';
import '../observability/app_log.dart';

/// Shrinks a picture before it goes up the wire.
///
/// A phone camera writes four to eight megabytes for a photo that reads the
/// same at 1600 pixels on the long edge. The upload is the slow half of sending
/// a picture, so the file is resized here first and the original is kept when
/// the resize cannot run or makes the file bigger.
class ImageCompressor {
  const ImageCompressor._();

  static const int maxSide = 1600;
  static const int quality = 82;

  /// The bytes to upload, and the extension that matches them.
  static Future<({List<int> bytes, String extension})> shrink(
    List<int> bytes,
    String extension,
  ) async {
    try {
      final shrunk = await FlutterImageCompress.compressWithList(
        Uint8List.fromList(bytes),
        minWidth: maxSide,
        minHeight: maxSide,
        quality: quality,
      );
      if (shrunk.length >= bytes.length) return (bytes: bytes, extension: extension);
      return (bytes: shrunk, extension: 'jpg');
    } catch (error, stack) {
      AppLog.warn('image_compressor', error, stack);
      // A format the compressor cannot read (some HEIC files) goes up as it is.
      return (bytes: bytes, extension: extension);
    }
  }
}
