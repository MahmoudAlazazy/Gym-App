import 'dart:async';
import 'dart:typed_data';

import 'package:video_frames/video_frames.dart';

/// What a clip is, before anything has been read out of it.
class VideoClipInfo {
  const VideoClipInfo({
    required this.path,
    required this.duration,
    required this.width,
    required this.height,
    required this.frameRate,
    required this.rotationDegrees,
  });

  final String path;
  final Duration duration;
  final int width;
  final int height;
  final double frameRate;

  /// The file's rotation metadata. The decoder already returns frames upright;
  /// it is kept because a report that says the clip was filmed sideways is a
  /// useful thing for a coach to know.
  final int rotationDegrees;

  bool get isUsable => duration > Duration.zero && width > 0 && height > 0;
}

/// One decoded frame, in the pixels the pose model wants.
class RgbaFrame {
  const RgbaFrame({
    required this.rgba,
    required this.width,
    required this.height,
    required this.timestampMs,
  });

  /// Row-major RGBA, `width * height * 4` bytes.
  final Uint8List rgba;
  final int width;
  final int height;

  /// Presentation time from the decoder, not the order it was read in.
  final int timestampMs;
}

/// Reads frames out of a video file.
///
/// This is an interface for one reason: the decoder is a platform plugin that
/// only runs on a phone, and the analysis that follows it is Dart that must be
/// testable here. A test hands the pipeline a fake source of frames with known
/// timestamps and knows exactly what the model was given.
abstract class VideoFrameSource {
  /// Opens [path] and reads what the file says about itself. Frames are scaled
  /// down so neither edge exceeds [maxDimension]: a pose model that works on a
  /// 256-pixel crop gains nothing from a 4K frame, and a phone pays for every
  /// pixel it has to move.
  Future<VideoClipInfo> open(String path, {int maxDimension = 640});

  /// Frames at roughly [sampleFps], in time order, each with its own
  /// presentation time. Stops early when [isCancelled] turns true.
  Stream<RgbaFrame> sample({
    required double sampleFps,
    bool Function()? isCancelled,
  });

  Future<void> close();
}

/// The device's own decoder, through `video_frames`.
///
/// No FFmpeg and no bundled codec: the frames come from MediaCodec on Android
/// and AVFoundation on iOS, so the app gains a few hundred kilobytes instead of
/// a hundred megabytes, and no GPL.
class DeviceVideoFrameSource implements VideoFrameSource {
  DeviceVideoFrameSource();

  VideoReader? _reader;
  VideoClipInfo? _info;

  @override
  Future<VideoClipInfo> open(String path, {int maxDimension = 640}) async {
    await close();
    final reader = await VideoReader.open(path, maxDimension: maxDimension);
    _reader = reader;
    final info = VideoClipInfo(
      path: path,
      duration: reader.info.duration,
      width: reader.info.width,
      height: reader.info.height,
      frameRate: reader.info.frameRate,
      rotationDegrees: reader.info.rotationDegrees,
    );
    _info = info;
    return info;
  }

  @override
  Stream<RgbaFrame> sample({
    required double sampleFps,
    bool Function()? isCancelled,
  }) async* {
    final reader = _reader;
    final info = _info;
    if (reader == null || info == null) {
      throw StateError('The clip has to be opened before frames can be read.');
    }
    final stepMs = (1000 / (sampleFps <= 0 ? 2 : sampleFps)).round();
    var nextTarget = 0;

    while (true) {
      if (isCancelled?.call() ?? false) return;
      final frame = await reader.nextFrame();
      if (frame == null) return;
      final timestamp = frame.pts.inMilliseconds;
      if (timestamp < nextTarget) continue;
      nextTarget = timestamp + stepMs;
      yield RgbaFrame(
        rgba: frame.rgba,
        width: frame.width,
        height: frame.height,
        timestampMs: timestamp,
      );
    }
  }

  @override
  Future<void> close() async {
    final reader = _reader;
    _reader = null;
    _info = null;
    if (reader == null) return;
    await reader.close();
  }
}
