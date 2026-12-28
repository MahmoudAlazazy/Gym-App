import 'dart:math' as math;

import '../analysis_report.dart';
import '../pattern.dart';
import '../pose.dart';
import 'pattern_evaluators.dart';
import 'movement_analysis.dart';
import 'pose_series.dart';

/// The exercise intelligence engine: a clip's poses in, a report out.
///
/// It is deliberately independent of video, of MediaPipe and of Flutter. It
/// takes landmarks that someone else produced, and everything it says can be
/// checked by handing it a different set of landmarks in a test. That is what
/// lets the rules be tested on synthetic bodies with known angles instead of
/// only on whatever clip happened to be at hand.
class PatternAnalysisEngine {
  const PatternAnalysisEngine({
    this.processor = const LandmarkSequenceProcessor(),
    this.phaseDetector = const MovementPhaseDetector(),
  });

  final LandmarkSequenceProcessor processor;
  final MovementPhaseDetector phaseDetector;

  AnalysisReport analyse({
    required PoseSequence sequence,
    required PatternSpec spec,
    required String formCheckId,
    required String exerciseLabel,
    required DateTime now,
    String? failureReason,
  }) {
    if (failureReason != null) {
      return _failed(formCheckId, spec, exerciseLabel, now, sequence, failureReason);
    }
    if (sequence.isEmpty) {
      return _failed(formCheckId, spec, exerciseLabel, now, sequence, 'no_frames');
    }

    final smoothed = processor.process(sequence.frames);
    final posed = smoothed.where((frame) => frame.hasPose).toList(growable: false);
    final coverage = smoothed.isEmpty ? 0.0 : posed.length / smoothed.length;

    final series = JointAngleCalculator.buildAll(smoothed);
    final heelLift = HeelLiftCalculator.build(smoothed, 'left');
    final view = _estimateView(posed);
    final visibility = _meanVisibility(posed, spec.requiredLandmarks);

    final signal = _signalFor(series, spec);
    final rawMovement = signal == null
        ? MovementAnalysis.empty
        : phaseDetector.analyse(
            signal: signal,
            decreasesOnEffort: spec.signal.decreasesOnEffort,
            minRange: spec.minRangeDegrees,
          );

    // The smoothed signal finds the turns, because a turn is a shape in time.
    // How far the body actually went is read from the unsmoothed angles at those
    // turns: smoothing lags, and a lagged extreme would make every rep look
    // shallower than it was.
    final movement = _withRawExtremes(rawMovement, _signalFor(JointAngleCalculator.buildAll(sequence.frames), spec));

    final limitations = <Limitation>[
      if (coverage < 0.25)
        Limitation(code: 'pose_rarely_visible', detail: '${(coverage * 100).round()}', blocksAnalysis: true),
      if (posed.length < 8)
        Limitation(code: 'clip_too_short', detail: '${posed.length}', blocksAnalysis: true),
      if (posed.isNotEmpty && visibility < 0.35)
        Limitation(
          code: 'body_partly_out_of_frame',
          detail: '${(visibility * 100).round()}',
          blocksAnalysis: true,
        ),
      if (signal == null)
        const Limitation(code: 'joint_never_visible', blocksAnalysis: true),
      if (spec.pattern != MovementPattern.hold &&
          signal != null &&
          movement.range < spec.minRangeDegrees)
        Limitation(
          code: 'no_repetition_detected',
          detail: '${movement.range.round()}',
        ),
      if (view.view != spec.preferredView)
        Limitation(code: 'camera_angle_mismatch', detail: spec.preferredView.name),
    ];

    final blocked = limitations.any((limitation) => limitation.blocksAnalysis);
    final context = EvaluationContext(
      spec: spec,
      view: view,
      movement: movement,
      series: series,
      coverage: coverage,
      meanVisibility: visibility,
      clipDuration: sequence.clipDuration,
      heelLift: heelLift,
    );

    final evaluator = evaluatorFor(spec.pattern);
    final issues = blocked ? const <FormIssue>[] : evaluator.evaluate(context);
    final positives = blocked ? const <String>[] : evaluator.positives(context);
    final improvements = blocked ? const <String>[] : evaluator.improvements(context);
    final ruleLimitations = blocked ? const <Limitation>[] : evaluator.limitations(context);

    final angles = <JointAngleMeasurement>[
      for (final key in <String>[
        'knee.left',
        'knee.right',
        'elbow.left',
        'elbow.right',
        'hip.left',
        'hip.right',
        'shoulderAbduction.left',
        'shoulderAbduction.right',
        'ankle.left',
        'ankle.right',
        'trunk',
      ])
        if (series[key]?.summarize() case final summary?) summary,
    ];

    return AnalysisReport(
      formCheckId: formCheckId,
      exerciseId: spec.id,
      pattern: spec.pattern.name,
      exerciseLabel: exerciseLabel,
      status: AnalysisStatus.completed,
      modelVersion: AnalysisReport.poseModelVersion,
      analysisVersion: AnalysisReport.currentAnalysisVersion,
      createdAt: now,
      clipDuration: sequence.clipDuration,
      sampledFrames: sequence.sampledFrames,
      poseFrames: posed.length,
      view: view,
      confidence: _confidence(
        coverage: coverage,
        visibility: visibility,
        view: view,
        repetitions: movement.repetitions.length,
      ),
      repetitions: movement.repetitions,
      phases: movement.phases,
      angles: angles,
      issues: issues,
      positives: positives,
      improvements: improvements,
      limitations: [...limitations, ...ruleLimitations],
      tempo: movement.tempo,
    );
  }

  AnalysisReport _failed(
    String formCheckId,
    PatternSpec spec,
    String exerciseLabel,
    DateTime now,
    PoseSequence sequence,
    String reason,
  ) =>
      AnalysisReport(
        formCheckId: formCheckId,
        exerciseId: spec.id,
        pattern: spec.pattern.name,
        exerciseLabel: exerciseLabel,
        status: AnalysisStatus.failed,
        modelVersion: AnalysisReport.poseModelVersion,
        analysisVersion: AnalysisReport.currentAnalysisVersion,
        createdAt: now,
        clipDuration: sequence.clipDuration,
        sampledFrames: sequence.sampledFrames,
        poseFrames: sequence.frames.where((f) => f.hasPose).length,
        view: CameraViewEstimate.unknown,
        confidence: 0,
        limitations: <Limitation>[Limitation(code: 'analysis_failed', detail: reason)],
        failureReason: reason,
      );

  /// The series the repetitions are counted from.
  ///
  /// A pattern names its own joint. The general pass has none to name, so it
  /// takes the joint that travelled furthest in this clip: whatever the client
  /// was doing, that is the movement worth counting.
  JointAngleSeries? _signalFor(Map<String, JointAngleSeries> series, PatternSpec spec) {
    if (spec.pattern == MovementPattern.generic) {
      return _widestSeries(series);
    }
    final joint = spec.signal.joint;
    if (joint == 'trunk') {
      // A single midline series, not one per side.
      final trunk = series['trunk'];
      if (trunk == null) return null;
      return JointAngleSeries(
        joint: trunk.joint,
        label: spec.signal.label,
        samples: trunk.samples,
      );
    }
    final left = series['$joint.left'];
    final right = series['$joint.right'];
    if (spec.signal.side == 'both' && left != null && right != null) {
      return JointAngleCalculator.averaged(left, right, joint: joint, label: spec.signal.label);
    }
    final single = left ?? right;
    if (single == null) return null;
    return JointAngleSeries(
      joint: single.joint,
      label: spec.signal.label,
      side: single.side,
      samples: single.samples,
    );
  }

  /// The joint that moved most across the clip, for the general pass.
  JointAngleSeries? _widestSeries(Map<String, JointAngleSeries> series) {
    JointAngleSeries? widest;
    double widestRange = 0;
    for (final entry in series.entries) {
      final summary = entry.value.summarize();
      if (summary == null) continue;
      if (summary.rangeOfMotion > widestRange) {
        widestRange = summary.rangeOfMotion;
        widest = entry.value;
      }
    }
    if (widest == null) return null;
    return JointAngleSeries(
      joint: widest.joint,
      label: 'joint travel',
      side: widest.side,
      samples: widest.samples,
    );
  }

  /// Re-reads each rep's extremes from the unsmoothed signal.
  MovementAnalysis _withRawExtremes(MovementAnalysis movement, JointAngleSeries? raw) {
    if (raw == null || movement.repetitions.isEmpty) return movement;
    final samples = raw.usable;
    if (samples.isEmpty) return movement;
    final reps = <DetectedRepetition>[];
    for (final rep in movement.repetitions) {
      var min = double.infinity;
      var max = -double.infinity;
      // The window is padded by half a second at each end: the smoothed signal
      // finds the turns a little late, and the raw extreme sits just outside a
      // window drawn on the smoothed boundaries.
      for (final sample in samples) {
        if (sample.timestampMs < rep.startMs - 500 || sample.timestampMs > rep.endMs + 500) continue;
        if (sample.degrees < min) min = sample.degrees;
        if (sample.degrees > max) max = sample.degrees;
      }
      if (!min.isFinite || !max.isFinite) {
        reps.add(rep);
        continue;
      }
      reps.add(DetectedRepetition(
        index: rep.index,
        startMs: rep.startMs,
        turnMs: rep.turnMs,
        endMs: rep.endMs,
        minAngle: min,
        maxAngle: max,
      ));
    }
    return MovementAnalysis(
      phases: movement.phases,
      repetitions: reps,
      tempo: movement.tempo,
      range: movement.range,
      minAngle: movement.minAngle,
      maxAngle: movement.maxAngle,
      signalLabel: movement.signalLabel,
    );
  }

  /// A view estimate from the shoulder line's apparent width.
  ///
  /// The body's own proportions are the ruler: a torso is roughly twice as tall
  /// as the shoulders are wide, so a shoulder line as wide as the torso is a
  /// body facing the camera, and a shoulder line a third of that is a body side
  /// on. It is an estimate, and the report says so.
  CameraViewEstimate _estimateView(List<PoseFrame> posed) {
    if (posed.isEmpty) return CameraViewEstimate.unknown;
    final spreads = <double>[];
    final hips = <double>[];
    for (final frame in posed) {
      final ls = frame.at(PoseLandmarkIndex.leftShoulder);
      final rs = frame.at(PoseLandmarkIndex.rightShoulder);
      final lh = frame.at(PoseLandmarkIndex.leftHip);
      final rh = frame.at(PoseLandmarkIndex.rightHip);
      if (ls == null || rs == null || lh == null || rh == null) continue;
      final shoulderMid = PoseGeometry.midpoint(ls, rs);
      final hipMid = PoseGeometry.midpoint(lh, rh);
      final torso = PoseGeometry.distance2d(shoulderMid, hipMid, frame.aspectRatio);
      if (torso <= 0) continue;
      spreads.add(
        PoseGeometry.distance2d(ls, rs, frame.aspectRatio) / torso,
      );
      hips.add(PoseGeometry.distance2d(lh, rh, frame.aspectRatio) / torso);
    }
    if (spreads.isEmpty) return CameraViewEstimate.unknown;
    final shoulderSpread = _median(spreads);
    final hipSpread = _median(hips);

    if (shoulderSpread >= 0.6) {
      return CameraViewEstimate(
        view: CameraView.front,
        confidence: ((shoulderSpread - 0.45) / 0.3).clamp(0.0, 1.0),
        shoulderSpread: shoulderSpread,
        hipSpread: hipSpread,
      );
    }
    if (shoulderSpread <= 0.3) {
      return CameraViewEstimate(
        view: CameraView.side,
        confidence: ((0.45 - shoulderSpread) / 0.3).clamp(0.0, 1.0),
        shoulderSpread: shoulderSpread,
        hipSpread: hipSpread,
      );
    }
    return CameraViewEstimate(
      view: CameraView.oblique,
      confidence: 0.35,
      shoulderSpread: shoulderSpread,
      hipSpread: hipSpread,
    );
  }

  double _meanVisibility(List<PoseFrame> posed, List<int> landmarks) {
    if (posed.isEmpty || landmarks.isEmpty) return 0;
    var sum = 0.0;
    var count = 0;
    for (final frame in posed) {
      for (final index in landmarks) {
        final point = frame.at(index);
        if (point == null) continue;
        sum += point.visibility;
        count++;
      }
    }
    return count == 0 ? 0 : sum / count;
  }

  /// One number for "how much of this report is backed by what the model could
  /// see". It is a weighted average of the things that make a report trustworthy
  /// and nothing else: it is not a score of the client's technique, and no
  /// exercise rule reads it.
  double _confidence({
    required double coverage,
    required double visibility,
    required CameraViewEstimate view,
    required int repetitions,
  }) {
    final repetitionFactor = (repetitions / 3).clamp(0.0, 1.0);
    return (0.30 * view.confidence + 0.40 * visibility + 0.20 * coverage + 0.10 * repetitionFactor)
        .clamp(0.0, 1.0);
  }

  double _median(List<double> values) {
    final sorted = [...values]..sort();
    final middle = sorted.length ~/ 2;
    if (sorted.length.isOdd) return sorted[middle];
    return (sorted[middle - 1] + sorted[middle]) / 2;
  }
}

/// A tiny convenience so a caller does not have to know the average of an empty
/// list is a lie.
double safeAverage(Iterable<double> values) {
  if (values.isEmpty) return 0;
  return values.reduce((a, b) => a + b) / values.length;
}

/// Clamps a value into a range, named so a reader does not have to parse
/// `math.min(math.max(...))` at the call site.
double clampDouble(double value, double low, double high) =>
    math.min(math.max(value, low), high);
