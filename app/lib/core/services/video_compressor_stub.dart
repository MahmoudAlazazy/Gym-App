import 'dart:typed_data';

/// Nothing to compress where there is no file system to read the clip from.
class VideoCompressor {
  const VideoCompressor._();

  static Future<Uint8List?> shrinkTo720(String path) async => null;
}
