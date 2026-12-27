import 'dart:io';
import 'dart:typed_data';

import 'package:video_compress/video_compress.dart';

/// Compresses a recorded clip to 720p and hands back its bytes.
///
/// A phone writes ten to thirty megabytes for a clip that reads the same at
/// 720p. Returns null when the compressor cannot run or makes the file bigger,
/// so the caller uploads what it had.
class VideoCompressor {
  const VideoCompressor._();

  static Future<Uint8List?> shrinkTo720(String path) async {
    try {
      final original = await File(path).length();
      final info = await VideoCompress.compressVideo(
        path,
        quality: VideoQuality.Res1280x720Quality,
        deleteOrigin: false,
        includeAudio: true,
      );
      final out = info?.file;
      if (out == null) return null;
      final bytes = await out.readAsBytes();
      if (bytes.length >= original) return null;
      return bytes;
    } catch (_) {
      return null;
    } finally {
      await VideoCompress.deleteAllCache().catchError((_) => null);
    }
  }
}
