import 'package:mediapipe_vision/mediapipe_vision.dart';

import '../domain/pose.dart';
import 'video_frame_source.dart';

/// Runs Google's pose model over frames, one at a time.
///
/// The interface exists so the pipeline can be tested without a phone: the
/// plugin only runs on a device, and everything downstream of the landmarks is
/// ordinary Dart.
abstract class PoseDetector {
  /// Creates the model. Throws [MediaPipeException] when this build or this
  /// device cannot run it, with the reason in `fix`.
  Future<void> open();

  /// Detects the pose in one frame. The timestamp has to increase from call to
  /// call: the model tracks a body across frames, and time going backwards
  /// breaks the track.
  Future<PoseFrame> detect(RgbaFrame frame);

  Future<void> close();
}

/// MediaPipe Pose Landmarker, in VIDEO mode.
///
/// VIDEO mode is the one the spec asks for and the one a recorded clip needs:
/// every submitted frame is processed, in order, and the result comes back for
/// that frame. It is not LIVE_STREAM, which drops frames to keep up with a
/// camera, and not IMAGE, which would treat every frame as a fresh stranger and
/// lose the tracking that makes a joint's movement readable.
class MediaPipePoseDetector implements PoseDetector {
  MediaPipePoseDetector({
    this.numPoses = 1,
    this.minDetectionConfidence = 0.5,
    this.minPresenceConfidence = 0.5,
    this.minTrackingConfidence = 0.5,
  });

  final int numPoses;
  final double minDetectionConfidence;
  final double minPresenceConfidence;
  final double minTrackingConfidence;

  PoseLandmarker? _task;
  int _lastTimestamp = -1;

  @override
  Future<void> open() async {
    if (_task != null) return;
    _task = await PoseLandmarker.create(
      PoseLandmarkerOptions(
        // The model is bundled into the app at build time; nothing is
        // downloaded at run time and no frame leaves the phone.
        model: VisionModels.poseLandmarker,
        runningMode: RunningMode.video,
        numPoses: numPoses,
        minPoseDetectionConfidence: minDetectionConfidence,
        minPosePresenceConfidence: minPresenceConfidence,
        minTrackingConfidence: minTrackingConfidence,
      ),
    );
  }

  @override
  Future<PoseFrame> detect(RgbaFrame frame) async {
    final task = _task;
    if (task == null) throw StateError('The pose model has to be opened first.');

    // The runtime refuses a timestamp that does not strictly increase. Two
    // sampled frames can share a presentation time on a variable-frame-rate
    // clip, so the second one is nudged forward by a millisecond rather than
    // crashing the run.
    var timestamp = frame.timestampMs;
    if (timestamp <= _lastTimestamp) timestamp = _lastTimestamp + 1;
    _lastTimestamp = timestamp;

    final result = await task.detectForVideo(
      VisionImage.fromPixels(
        pixels: frame.rgba,
        width: frame.width,
        height: frame.height,
        format: VisionPixelFormat.rgba,
      ),
      timestampMilliseconds: timestamp,
    );

    if (result.poseLandmarks.isEmpty) {
      return PoseFrame(
        timestampMs: timestamp,
        imageWidth: frame.width,
        imageHeight: frame.height,
        landmarks: const <PoseLandmark>[],
      );
    }

    final points = result.poseLandmarks.first;
    final world = result.poseWorldLandmarks.isEmpty
        ? const <Landmark>[]
        : result.poseWorldLandmarks.first;

    return PoseFrame(
      timestampMs: timestamp,
      imageWidth: result.imageWidth,
      imageHeight: result.imageHeight,
      landmarks: <PoseLandmark>[
        for (final point in points)
          PoseLandmark(
            x: point.x,
            y: point.y,
            z: point.z,
            visibility: point.visibility ?? 0,
            presence: point.presence ?? 0,
          ),
      ],
      worldLandmarks: <PoseLandmark>[
        for (final point in world)
          PoseLandmark(
            x: point.x,
            y: point.y,
            z: point.z,
            visibility: point.visibility ?? 0,
            presence: point.presence ?? 0,
          ),
      ],
    );
  }

  @override
  Future<void> close() async {
    final task = _task;
    _task = null;
    _lastTimestamp = -1;
    if (task == null) return;
    await task.dispose();
  }
}
