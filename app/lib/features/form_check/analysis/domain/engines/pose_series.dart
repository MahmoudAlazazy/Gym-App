import 'dart:math' as math;

import '../analysis_report.dart';
import '../pose.dart';

/// One joint's angle at one moment.
class AngleSample {
  const AngleSample({
    required this.timestampMs,
    required this.degrees,
    required this.visibility,
  });

  final int timestampMs;
  final double degrees;

  /// Mean visibility of the three points the angle was built from, 0 to 1.
  final double visibility;

  bool get isUsable => visibility >= 0.5;
}

/// A joint's angle across a clip, in time order.
class JointAngleSeries {
  const JointAngleSeries({
    required this.joint,
    required this.label,
    required this.samples,
    this.side,
  });

  final String joint;
  final String label;
  final String? side;
  final List<AngleSample> samples;

  bool get isEmpty => samples.where((s) => s.isUsable).isEmpty;

  List<AngleSample> get usable =>
      samples.where((s) => s.isUsable).toList(growable: false);

  /// The joint's range over the clip, or null when nothing usable was seen.
  JointAngleMeasurement? summarize() {
    final usable = this.usable;
    if (usable.isEmpty) return null;
    var min = double.infinity;
    var max = -double.infinity;
    var sum = 0.0;
    var minAt = usable.first.timestampMs;
    var visibility = 0.0;
    for (final sample in usable) {
      if (sample.degrees < min) {
        min = sample.degrees;
        minAt = sample.timestampMs;
      }
      if (sample.degrees > max) max = sample.degrees;
      sum += sample.degrees;
      visibility += sample.visibility;
    }
    return JointAngleMeasurement(
      joint: joint,
      label: label,
      side: side,
      minDegrees: min,
      maxDegrees: max,
      meanDegrees: sum / usable.length,
      atMinMs: minAt,
      visibility: visibility / usable.length,
    );
  }

  /// The angle nearest a moment, within [toleranceMs]. A check that points at a
  /// timestamp has to read the joint at that timestamp, not at whatever the
  /// nearest sample happens to be a second away.
  AngleSample? nearest(int timestampMs, {int toleranceMs = 400}) {
    AngleSample? best;
    var bestGap = 1 << 30;
    for (final sample in samples) {
      final gap = (sample.timestampMs - timestampMs).abs();
      if (gap < bestGap && gap <= toleranceMs) {
        best = sample;
        bestGap = gap;
      }
    }
    return best;
  }
}

/// Turns a clip's raw landmarks into the sequences the rules read.
///
/// Two things happen here, and both matter more than they look:
///
/// * **Smoothing.** MediaPipe jitters a point by a degree or two between frames
///   even when the body is still. A raw minimum is therefore a noise minimum,
///   and a rep counted on raw values is a rep counted on jitter. An exponential
///   moving average with a short memory is enough to keep a real turn sharp and
///   lose the shake.
/// * **Gaps.** A landmark the model could not see is not a zero and not a
///   repeat of the last frame: it is missing. A short gap (a hand passing in
///   front of a knee) is bridged so the angle series stays continuous; a long
///   one is left missing, and the rules that needed it report themselves as
///   unavailable instead of reading a made-up number.
class LandmarkSequenceProcessor {
  const LandmarkSequenceProcessor({
    this.alpha = 0.6,
    this.minVisibility = 0.5,
    this.maxBridgeFrames = 4,
  });

  /// Weight of the newest frame. Higher follows the body faster, lower smooths
  /// harder.
  final double alpha;

  /// Below this the model is guessing where the point is.
  final double minVisibility;

  /// How many consecutive missing frames may be filled from their neighbours.
  final int maxBridgeFrames;

  List<PoseFrame> process(List<PoseFrame> frames) {
    if (frames.isEmpty) return const <PoseFrame>[];

    // Pass 1: mark what is actually visible in each frame, and keep the raw
    // value of every point the model did report.
    final known = <int, Map<int, PoseLandmark>>{};
    for (var index = 0; index < PoseLandmarkIndex.count; index++) {
      known[index] = <int, PoseLandmark>{};
    }
    for (var frameIndex = 0; frameIndex < frames.length; frameIndex++) {
      final frame = frames[frameIndex];
      if (!frame.hasPose) continue;
      for (var index = 0; index < PoseLandmarkIndex.count; index++) {
        final point = frame.at(index);
        if (_isVisible(point)) known[index]![frameIndex] = point!;
      }
    }

    // Pass 2: bridge a short gap between two sightings, so a hand passing in
    // front of a knee does not split one rep into two.
    for (var index = 0; index < PoseLandmarkIndex.count; index++) {
      final seen = known[index]!;
      final order = seen.keys.toList()..sort();
      for (var i = 0; i + 1 < order.length; i++) {
        final from = order[i];
        final to = order[i + 1];
        final gap = to - from - 1;
        if (gap <= 0 || gap > maxBridgeFrames) continue;
        final start = seen[from]!;
        final end = seen[to]!;
        for (var step = 1; step <= gap; step++) {
          final t = step / (gap + 1);
          seen[from + step] = PoseLandmark(
            x: start.x + (end.x - start.x) * t,
            y: start.y + (end.y - start.y) * t,
            z: start.z + (end.z - start.z) * t,
            // Bridged, not seen: usable enough to keep a series continuous, and
            // marked down so a confidence that averages it knows the difference.
            visibility: math.min(start.visibility, end.visibility) * 0.9,
            presence: math.min(start.presence, end.presence) * 0.9,
          );
        }
      }
    }

    // Pass 3: smooth what is known, and leave what is not known empty rather
    // than inventing a position for it.
    final smoothed = <PoseFrame>[];
    final previous = <int, PoseLandmark>{};
    for (var frameIndex = 0; frameIndex < frames.length; frameIndex++) {
      final frame = frames[frameIndex];
      if (!frame.hasPose) {
        smoothed.add(frame);
        continue;
      }
      final points = <PoseLandmark>[];
      for (var index = 0; index < PoseLandmarkIndex.count; index++) {
        final raw = known[index]![frameIndex];
        if (raw == null) {
          // Not seen and not bridgeable: the list keeps its shape, and the
          // visibility says there is nothing here.
          points.add(const PoseLandmark(x: 0, y: 0, z: 0, visibility: 0, presence: 0));
          continue;
        }
        final last = previous[index];
        final point = last == null
            ? raw
            : PoseLandmark(
                x: last.x + (raw.x - last.x) * alpha,
                y: last.y + (raw.y - last.y) * alpha,
                z: last.z + (raw.z - last.z) * alpha,
                visibility: raw.visibility,
                presence: raw.presence,
              );
        previous[index] = point;
        points.add(point);
      }
      smoothed.add(PoseFrame(
        timestampMs: frame.timestampMs,
        imageWidth: frame.imageWidth,
        imageHeight: frame.imageHeight,
        landmarks: points,
        worldLandmarks: frame.worldLandmarks,
      ));
    }
    return smoothed;
  }

  bool _isVisible(PoseLandmark? landmark) {
    if (landmark == null) return false;
    if (!landmark.isFinite) return false;
    return landmark.visibility >= minVisibility && landmark.presence >= minVisibility;
  }
}

/// Reads joint angles out of a smoothed sequence.
///
/// Angles come from the world landmarks when the model returned them, because
/// normalised coordinates are stretched by the frame's shape and an angle
/// measured on them is not the angle the body made. Without world landmarks the
/// image coordinates are corrected for the aspect ratio instead, which is the
/// best that can be done from a single view.
abstract final class JointAngleCalculator {
  /// Every series a rule set can ask for, keyed the way a rule refers to it.
  static Map<String, JointAngleSeries> buildAll(List<PoseFrame> frames) {
    final series = <String, JointAngleSeries>{};
    for (final side in PoseLandmarkIndex.sides) {
      _add(series, knee(frames, side));
      _add(series, elbow(frames, side));
      _add(series, shoulder(frames, side));
      _add(series, hip(frames, side));
      _add(series, shoulderAbduction(frames, side));
      _add(series, ankle(frames, side));
    }
    _add(series, trunkLean(frames));
    _add(series, bodyLine(frames, 'left'));
    _add(series, bodyLine(frames, 'right'));
    return series;
  }

  static void _add(Map<String, JointAngleSeries> into, JointAngleSeries series) {
    if (series.isEmpty) return;
    into[series.side == null ? series.joint : '${series.joint}.${series.side}'] = series;
  }

  /// Hip–knee–ankle. 180 is a straight leg, 90 is a right angle.
  static JointAngleSeries knee(List<PoseFrame> frames, String side) => _triple(
        frames,
        joint: 'knee',
        label: 'knee',
        side: side,
        a: PoseLandmarkIndex.of(side, PoseLandmarkIndex.leftHip),
        vertex: PoseLandmarkIndex.of(side, PoseLandmarkIndex.leftKnee),
        b: PoseLandmarkIndex.of(side, PoseLandmarkIndex.leftAnkle),
      );

  /// Shoulder–elbow–wrist. 180 is a straight arm.
  static JointAngleSeries elbow(List<PoseFrame> frames, String side) => _triple(
        frames,
        joint: 'elbow',
        label: 'elbow',
        side: side,
        a: PoseLandmarkIndex.of(side, PoseLandmarkIndex.leftShoulder),
        vertex: PoseLandmarkIndex.of(side, PoseLandmarkIndex.leftElbow),
        b: PoseLandmarkIndex.of(side, PoseLandmarkIndex.leftWrist),
      );

  /// Hip–shoulder–elbow: how far the upper arm sits from the torso.
  static JointAngleSeries shoulder(List<PoseFrame> frames, String side) => _triple(
        frames,
        joint: 'shoulder',
        label: 'shoulder',
        side: side,
        a: PoseLandmarkIndex.of(side, PoseLandmarkIndex.leftHip),
        vertex: PoseLandmarkIndex.of(side, PoseLandmarkIndex.leftShoulder),
        b: PoseLandmarkIndex.of(side, PoseLandmarkIndex.leftElbow),
      );

  /// Shoulder–hip–knee: how far the thigh sits from the torso.
  static JointAngleSeries hip(List<PoseFrame> frames, String side) => _triple(
        frames,
        joint: 'hip',
        label: 'hip',
        side: side,
        a: PoseLandmarkIndex.of(side, PoseLandmarkIndex.leftShoulder),
        vertex: PoseLandmarkIndex.of(side, PoseLandmarkIndex.leftHip),
        b: PoseLandmarkIndex.of(side, PoseLandmarkIndex.leftKnee),
      );

  /// Torso line against the upper arm: 0 with the arm down, 90 at shoulder
  /// height, 180 overhead. This is the signal a lateral raise is counted from.
  static JointAngleSeries shoulderAbduction(List<PoseFrame> frames, String side) => _triple(
        frames,
        joint: 'shoulderAbduction',
        label: 'shoulder abduction',
        side: side,
        a: PoseLandmarkIndex.of(side, PoseLandmarkIndex.leftHip),
        vertex: PoseLandmarkIndex.of(side, PoseLandmarkIndex.leftShoulder),
        b: PoseLandmarkIndex.of(side, PoseLandmarkIndex.leftElbow),
      );

  /// Knee–ankle–toe: 90 is a foot at a right angle to the shin, larger is the
  /// foot pointed down. This is the signal a calf raise is counted from.
  static JointAngleSeries ankle(List<PoseFrame> frames, String side) => _triple(
        frames,
        joint: 'ankle',
        label: 'ankle',
        side: side,
        a: PoseLandmarkIndex.of(side, PoseLandmarkIndex.leftKnee),
        vertex: PoseLandmarkIndex.of(side, PoseLandmarkIndex.leftAnkle),
        b: PoseLandmarkIndex.of(side, PoseLandmarkIndex.leftFootIndex),
      );

  /// How far the shoulder line leans from upright, in degrees. 0 is standing
  /// tall, 90 is lying flat.
  static JointAngleSeries trunkLean(List<PoseFrame> frames) {
    final samples = <AngleSample>[];
    for (final frame in frames) {
      final ls = frame.at(PoseLandmarkIndex.leftShoulder);
      final rs = frame.at(PoseLandmarkIndex.rightShoulder);
      final lh = frame.at(PoseLandmarkIndex.leftHip);
      final rh = frame.at(PoseLandmarkIndex.rightHip);
      if (ls == null || rs == null || lh == null || rh == null) continue;
      final visibility = _min(ls.visibility, rs.visibility, lh.visibility, rh.visibility);
      if (visibility <= 0) {
        samples.add(AngleSample(timestampMs: frame.timestampMs, degrees: 0, visibility: 0));
        continue;
      }
      final shoulder = PoseGeometry.midpoint(ls, rs);
      final hip = PoseGeometry.midpoint(lh, rh);
      samples.add(AngleSample(
        timestampMs: frame.timestampMs,
        degrees: PoseGeometry.leanFromVertical(shoulder, hip, frame.aspectRatio),
        visibility: visibility,
      ));
    }
    return JointAngleSeries(joint: 'trunk', label: 'torso lean', samples: samples);
  }

  /// Shoulder–hip–ankle: 180 is a body in one line, the shape a push-up holds.
  static JointAngleSeries bodyLine(List<PoseFrame> frames, String side) => _triple(
        frames,
        joint: 'bodyLine',
        label: 'body line',
        side: side,
        a: PoseLandmarkIndex.of(side, PoseLandmarkIndex.leftShoulder),
        vertex: PoseLandmarkIndex.of(side, PoseLandmarkIndex.leftHip),
        b: PoseLandmarkIndex.of(side, PoseLandmarkIndex.leftAnkle),
      );

  static JointAngleSeries _triple(
    List<PoseFrame> frames, {
    required String joint,
    required String label,
    required String side,
    required int a,
    required int vertex,
    required int b,
  }) {
    final samples = <AngleSample>[];
    for (final frame in frames) {
      final pa = frame.at(a);
      final pv = frame.at(vertex);
      final pb = frame.at(b);
      if (pa == null || pv == null || pb == null) continue;
      final visibility = _min(pa.visibility, pv.visibility, pb.visibility);
      if (visibility <= 0) {
        samples.add(AngleSample(timestampMs: frame.timestampMs, degrees: 0, visibility: 0));
        continue;
      }
      final wa = frame.world(a);
      final wv = frame.world(vertex);
      final wb = frame.world(b);
      final degrees = (frame.hasWorld && wa != null && wv != null && wb != null)
          ? PoseGeometry.angleAt3d(wa, wv, wb)
          : PoseGeometry.angleAt2d(pa, pv, pb, frame.aspectRatio);
      samples.add(AngleSample(
        timestampMs: frame.timestampMs,
        degrees: degrees,
        visibility: visibility,
      ));
    }
    return JointAngleSeries(joint: joint, label: label, side: side, samples: samples);
  }

  /// One joint measured on both sides, averaged frame by frame.
  ///
  /// The two sides of a body do not move identically, and a rep counted from
  /// only the near leg would disagree with one counted from the far leg. Where
  /// only one side is visible the average is that side, and its visibility says
  /// so.
  static JointAngleSeries averaged(
    JointAngleSeries left,
    JointAngleSeries right, {
    required String joint,
    required String label,
  }) {
    final byTime = <int, List<AngleSample>>{};
    for (final sample in left.samples) {
      byTime.putIfAbsent(sample.timestampMs, () => <AngleSample>[]).add(sample);
    }
    for (final sample in right.samples) {
      byTime.putIfAbsent(sample.timestampMs, () => <AngleSample>[]).add(sample);
    }
    final timestamps = byTime.keys.toList()..sort();
    final samples = <AngleSample>[];
    for (final timestamp in timestamps) {
      final group = byTime[timestamp]!;
      var sum = 0.0;
      var visibility = 0.0;
      var seen = 0;
      for (final sample in group) {
        if (sample.visibility <= 0) continue;
        sum += sample.degrees;
        visibility += sample.visibility;
        seen++;
      }
      samples.add(AngleSample(
        timestampMs: timestamp,
        degrees: seen == 0 ? 0 : sum / seen,
        visibility: seen == 0 ? 0 : visibility / seen,
      ));
    }
    return JointAngleSeries(joint: joint, label: label, samples: samples);
  }

  static double _min(double a, double b, double c, [double? d]) {
    var value = math.min(a, b);
    value = math.min(value, c);
    if (d != null) value = math.min(value, d);
    return value;
  }
}

/// A heel's height above the toe, as a fraction of the shin's length.
///
/// A heel that lifts in a squat is a real, visible thing: the heel landmark
/// climbs above the toe landmark while the knee stays where it is. It is kept
/// apart from the angle series because it is a ratio, not an angle, and mixing
/// the two in one list would make a "degrees" field mean two things.
class HeelLiftSample {
  const HeelLiftSample({required this.timestampMs, required this.ratio, required this.visibility});

  final int timestampMs;

  /// Positive when the heel is above the toe. Scaled by the shin, so a close
  /// camera and a far one give the same number.
  final double ratio;
  final double visibility;
}

class HeelLiftSeries {
  const HeelLiftSeries({required this.side, required this.samples});

  final String side;
  final List<HeelLiftSample> samples;

  HeelLiftSample? get worst {
    HeelLiftSample? best;
    for (final sample in samples) {
      if (sample.visibility < 0.5) continue;
      if (best == null || sample.ratio > best.ratio) best = sample;
    }
    return best;
  }

  static const HeelLiftSeries empty = HeelLiftSeries(side: 'left', samples: <HeelLiftSample>[]);
}

abstract final class HeelLiftCalculator {
  /// Reads the heel's rise from the heel, toe and knee landmarks.
  static HeelLiftSeries build(List<PoseFrame> frames, String side) {
    final samples = <HeelLiftSample>[];
    for (final frame in frames) {
      final heel = frame.at(PoseLandmarkIndex.of(side, PoseLandmarkIndex.leftHeel));
      final toe = frame.at(PoseLandmarkIndex.of(side, PoseLandmarkIndex.leftFootIndex));
      final knee = frame.at(PoseLandmarkIndex.of(side, PoseLandmarkIndex.leftKnee));
      if (heel == null || toe == null || knee == null) continue;
      final visibility = math.min(heel.visibility, math.min(toe.visibility, knee.visibility));
      final shin = PoseGeometry.distance2d(knee, toe, frame.aspectRatio);
      if (shin <= 0) continue;
      // y grows downward, so a heel above the toe is a negative difference.
      final rise = (toe.y - heel.y) / shin;
      samples.add(HeelLiftSample(
        timestampMs: frame.timestampMs,
        ratio: rise,
        visibility: visibility,
      ));
    }
    return HeelLiftSeries(side: side, samples: samples);
  }
}
