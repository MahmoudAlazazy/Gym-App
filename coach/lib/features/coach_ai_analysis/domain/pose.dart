import 'dart:math' as math;

/// The 33 landmarks MediaPipe's Pose Landmarker returns, by index.
///
/// The names are Google's own. "Left" is the subject's left, which is the
/// right-hand side of the picture: a check that compares a left knee to a left
/// ankle has to use the same side on both, never the picture's side.
abstract final class PoseLandmarkIndex {
  static const int nose = 0;
  static const int leftEyeInner = 1;
  static const int leftEye = 2;
  static const int leftEyeOuter = 3;
  static const int rightEyeInner = 4;
  static const int rightEye = 5;
  static const int rightEyeOuter = 6;
  static const int leftEar = 7;
  static const int rightEar = 8;
  static const int mouthLeft = 9;
  static const int mouthRight = 10;
  static const int leftShoulder = 11;
  static const int rightShoulder = 12;
  static const int leftElbow = 13;
  static const int rightElbow = 14;
  static const int leftWrist = 15;
  static const int rightWrist = 16;
  static const int leftPinky = 17;
  static const int rightPinky = 18;
  static const int leftIndex = 19;
  static const int rightIndex = 20;
  static const int leftThumb = 21;
  static const int rightThumb = 22;
  static const int leftHip = 23;
  static const int rightHip = 24;
  static const int leftKnee = 25;
  static const int rightKnee = 26;
  static const int leftAnkle = 27;
  static const int rightAnkle = 28;
  static const int leftHeel = 29;
  static const int rightHeel = 30;
  static const int leftFootIndex = 31;
  static const int rightFootIndex = 32;

  /// The model always returns 33, so a shorter list is not a pose.
  static const int count = 33;

  /// The two sides, spelled the way a coach reads them.
  static const List<String> sides = <String>['left', 'right'];

  /// The index of one side's joint, e.g. `of('left', PoseJoint.knee)`.
  static int of(String side, int joint) => side == 'left' ? joint : joint + 1;

  /// Every index the skeleton draws, in the order a body reads: head, arms,
  /// trunk, legs.
  static const List<int> all = <int>[
    nose,
    leftShoulder,
    rightShoulder,
    leftElbow,
    rightElbow,
    leftWrist,
    rightWrist,
    leftHip,
    rightHip,
    leftKnee,
    rightKnee,
    leftAnkle,
    rightAnkle,
    leftHeel,
    rightHeel,
    leftFootIndex,
    rightFootIndex,
  ];

  /// A landmark's name, for a report that has to say which point it looked at.
  static String label(int index) {
    for (final entry in _labels.entries) {
      if (entry.value == index) return entry.key;
    }
    return 'landmark $index';
  }

  static const Map<String, int> _labels = <String, int>{
    'nose': nose,
    'left shoulder': leftShoulder,
    'right shoulder': rightShoulder,
    'left elbow': leftElbow,
    'right elbow': rightElbow,
    'left wrist': leftWrist,
    'right wrist': rightWrist,
    'left hip': leftHip,
    'right hip': rightHip,
    'left knee': leftKnee,
    'right knee': rightKnee,
    'left ankle': leftAnkle,
    'right ankle': rightAnkle,
    'left heel': leftHeel,
    'right heel': rightHeel,
    'left foot': leftFootIndex,
    'right foot': rightFootIndex,
  };
}

/// One point of the skeleton, as the model reported it.
///
/// Image space: [x] and [y] are fractions of the frame's width and height, so
/// they do not know the frame's shape; [z] is scaled like [x], with smaller
/// values nearer the camera. It is a relative depth, not metres.
///
/// [visibility] is how much of the point the model believes it can see and
/// [presence] how sure it is the point exists at all. Both are 0 to 1 when the
/// model reports them, and are kept exactly as reported: the threshold that
/// decides "usable" belongs to the analysis, not to the point.
class PoseLandmark {
  const PoseLandmark({
    required this.x,
    required this.y,
    required this.z,
    this.visibility = 0,
    this.presence = 0,
  });

  final double x;
  final double y;
  final double z;
  final double visibility;
  final double presence;

  bool get isFinite => x.isFinite && y.isFinite && z.isFinite;

  PoseLandmark lerpTo(PoseLandmark other, double t) => PoseLandmark(
        x: x + (other.x - x) * t,
        y: y + (other.y - y) * t,
        z: z + (other.z - z) * t,
        visibility: visibility + (other.visibility - visibility) * t,
        presence: presence + (other.presence - presence) * t,
      );

  @override
  String toString() =>
      'PoseLandmark(x: ${x.toStringAsFixed(3)}, y: ${y.toStringAsFixed(3)}, '
      'z: ${z.toStringAsFixed(3)}, visibility: ${visibility.toStringAsFixed(2)})';
}

/// One sampled frame's pose, with the timestamp it was sampled at.
///
/// The timestamp is the frame's own presentation time from the decoder, not the
/// order it was processed in, so a skipped frame leaves a real gap in the
/// sequence instead of shifting everything after it.
class PoseFrame {
  const PoseFrame({
    required this.timestampMs,
    required this.imageWidth,
    required this.imageHeight,
    required this.landmarks,
    this.worldLandmarks = const <PoseLandmark>[],
  });

  final int timestampMs;
  final int imageWidth;
  final int imageHeight;

  /// 33 points in image space, or empty when the frame held no pose.
  final List<PoseLandmark> landmarks;

  /// 33 points in metres from the body's centre, when the model returned them.
  ///
  /// Angles come from these when they exist: normalised coordinates are
  /// stretched by the frame's aspect ratio, so an angle measured on them is not
  /// the angle the body made.
  final List<PoseLandmark> worldLandmarks;

  bool get hasPose => landmarks.length >= PoseLandmarkIndex.count;

  bool get hasWorld => worldLandmarks.length >= PoseLandmarkIndex.count;

  Duration get timestamp => Duration(milliseconds: timestampMs);

  PoseLandmark? at(int index) {
    if (index < 0 || index >= landmarks.length) return null;
    return landmarks[index];
  }

  PoseLandmark? world(int index) {
    if (index < 0 || index >= worldLandmarks.length) return null;
    return worldLandmarks[index];
  }

  /// The frame's aspect ratio, for turning normalised x back into the same
  /// scale as y.
  double get aspectRatio =>
      imageHeight <= 0 ? 1 : imageWidth / imageHeight;

  static const PoseFrame empty = PoseFrame(
    timestampMs: 0,
    imageWidth: 0,
    imageHeight: 0,
    landmarks: <PoseLandmark>[],
  );
}

/// A clip's poses, in time order, and what was known about the clip they came
/// from.
class PoseSequence {
  const PoseSequence({
    required this.frames,
    required this.clipDuration,
    required this.sampledFrames,
    this.sourceWidth = 0,
    this.sourceHeight = 0,
    this.frameRate = 0,
  });

  /// Every sampled frame, including the ones with no pose in them: a frame
  /// where the model found nobody is a fact about the clip, not a gap to hide.
  final List<PoseFrame> frames;
  final Duration clipDuration;

  /// How many frames were submitted to the model. `frames.length` is the same
  /// number; it is kept so a report can say what it sampled without counting.
  final int sampledFrames;

  final int sourceWidth;
  final int sourceHeight;
  final double frameRate;

  List<PoseFrame> get posed => frames.where((f) => f.hasPose).toList(growable: false);

  /// The share of sampled frames that held a pose, 0 to 1.
  double get coverage {
    if (frames.isEmpty) return 0;
    return posed.length / frames.length;
  }

  bool get isEmpty => frames.isEmpty;

  Duration get firstTimestamp => frames.isEmpty ? Duration.zero : frames.first.timestamp;

  Duration get lastTimestamp => frames.isEmpty ? Duration.zero : frames.last.timestamp;
}

/// Which way the client's body faced the camera, as far as the skeleton can
/// tell.
enum CameraView {
  /// Shoulders and hips spread across the picture: left and right can be
  /// compared.
  front,

  /// Shoulders and hips stacked: depth and joint angles read well, left and
  /// right cannot be separated.
  side,

  /// Something between the two, or the body turned during the clip.
  oblique,
}

/// The view, with the measurement it was decided from.
///
/// This is an estimate, not a fact: a person who turns mid-set reads as
/// oblique, and a narrow-shouldered subject facing the camera can read as side.
/// Every report carries it so a coach can see why a check was or was not run.
class CameraViewEstimate {
  const CameraViewEstimate({
    required this.view,
    required this.confidence,
    required this.shoulderSpread,
    required this.hipSpread,
  });

  final CameraView view;

  /// 0 to 1. Low means the body turned or was too small in frame to tell.
  final double confidence;

  /// Apparent width of the shoulder line relative to the torso's length. A body
  /// facing the camera is wide; a body side-on is a stack of joints.
  final double shoulderSpread;
  final double hipSpread;

  static const CameraViewEstimate unknown = CameraViewEstimate(
    view: CameraView.oblique,
    confidence: 0,
    shoulderSpread: 0,
    hipSpread: 0,
  );

  String get label => switch (view) {
        CameraView.front => 'front',
        CameraView.side => 'side',
        CameraView.oblique => 'oblique',
      };
}

/// Geometry the analysis needs, in one place.
abstract final class PoseGeometry {
  /// The distance between two points in image space, with x put back on the
  /// same scale as y.
  static double distance2d(PoseLandmark a, PoseLandmark b, double aspectRatio) {
    final dx = (a.x - b.x) * aspectRatio;
    final dy = a.y - b.y;
    return math.sqrt(dx * dx + dy * dy);
  }

  /// The angle at [vertex], between the lines to [a] and to [b], in degrees.
  ///
  /// 180 is a straight line. Zero is the two limbs folded onto each other.
  /// Image space is aspect-corrected first, because a 16:9 frame stretches x
  /// and would turn a right angle into something else.
  static double angleAt2d(
    PoseLandmark a,
    PoseLandmark vertex,
    PoseLandmark b,
    double aspectRatio,
  ) {
    final ax = (a.x - vertex.x) * aspectRatio;
    final ay = a.y - vertex.y;
    final bx = (b.x - vertex.x) * aspectRatio;
    final by = b.y - vertex.y;
    return _angleBetween(ax, ay, bx, by);
  }

  /// The same angle from world landmarks, in metres: no aspect correction
  /// needed, and depth counts.
  static double angleAt3d(PoseLandmark a, PoseLandmark vertex, PoseLandmark b) {
    final ax = a.x - vertex.x, ay = a.y - vertex.y, az = a.z - vertex.z;
    final bx = b.x - vertex.x, by = b.y - vertex.y, bz = b.z - vertex.z;
    final dot = ax * bx + ay * by + az * bz;
    final magA = math.sqrt(ax * ax + ay * ay + az * az);
    final magB = math.sqrt(bx * bx + by * by + bz * bz);
    if (magA == 0 || magB == 0) return 180;
    final cosine = (dot / (magA * magB)).clamp(-1.0, 1.0);
    return math.acos(cosine) * 180 / math.pi;
  }

  static double _angleBetween(double ax, double ay, double bx, double by) {
    final magA = math.sqrt(ax * ax + ay * ay);
    final magB = math.sqrt(bx * bx + by * by);
    if (magA == 0 || magB == 0) return 180;
    final cosine = ((ax * bx + ay * by) / (magA * magB)).clamp(-1.0, 1.0);
    return math.acos(cosine) * 180 / math.pi;
  }

  /// How far a line leans from straight up, in degrees. 0 is upright, 90 is
  /// flat.
  static double leanFromVertical(PoseLandmark top, PoseLandmark bottom, double aspectRatio) {
    final dx = (top.x - bottom.x) * aspectRatio;
    final dy = top.y - bottom.y;
    if (dx == 0 && dy == 0) return 0;
    return math.atan2(dx.abs(), dy.abs()) * 180 / math.pi;
  }

  static PoseLandmark midpoint(PoseLandmark a, PoseLandmark b) => PoseLandmark(
        x: (a.x + b.x) / 2,
        y: (a.y + b.y) / 2,
        z: (a.z + b.z) / 2,
        visibility: math.min(a.visibility, b.visibility),
        presence: math.min(a.presence, b.presence),
      );
}
