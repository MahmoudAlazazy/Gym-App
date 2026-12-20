import 'dart:math' as math;

import '../analysis_report.dart';
import '../exercise_spec.dart';
import '../pose.dart';
import 'movement_analysis.dart';
import 'pose_series.dart';

/// Everything a rule reads, gathered once per clip.
class EvaluationContext {
  const EvaluationContext({
    required this.spec,
    required this.view,
    required this.movement,
    required this.series,
    required this.coverage,
    required this.meanVisibility,
    required this.clipDuration,
    this.heelLift,
  });

  final ExerciseSpec spec;
  final CameraViewEstimate view;
  final MovementAnalysis movement;
  final Map<String, JointAngleSeries> series;

  /// Share of sampled frames that held a pose.
  final double coverage;

  /// Mean visibility of the exercise's required landmarks across posed frames.
  final double meanVisibility;

  final Duration clipDuration;

  /// The heel's rise above the toe, when the clip let it be measured.
  final HeelLiftSeries? heelLift;

  JointAngleSeries? seriesOf(String key) => series[key];

  /// The joint's value nearest a moment.
  double? at(String key, int timestampMs, {int toleranceMs = 400}) =>
      series[key]?.nearest(timestampMs, toleranceMs: toleranceMs)?.degrees;

  /// How much of the evidence a rule reads was actually seen, 0 to 1.
  ///
  /// This is not a probability: it is the mean visibility of the points the rule
  /// used, marked down when the clip holds fewer than two reps to check the rule
  /// against.
  double confidenceFor(String key) {
    final target = series[key];
    if (target == null) return 0;
    final usable = target.usable;
    if (usable.isEmpty) return 0;
    var sum = 0.0;
    for (final sample in usable) {
      sum += sample.visibility;
    }
    final visibility = sum / usable.length;
    final reps = movement.repetitions.length;
    final repetitionFactor = reps >= 2 ? 1.0 : (reps == 1 ? 0.85 : 0.6);
    return (visibility * repetitionFactor).clamp(0.0, 1.0);
  }

  /// The knee series the rules should use: one side when the view separates the
  /// sides, both averaged otherwise.
  JointAngleSeries? sideAware(String joint) {
    if (view.view == CameraView.front) {
      final left = series['$joint.left'];
      final right = series['$joint.right'];
      if (left != null && right != null) {
        return JointAngleCalculator.averaged(
          left,
          right,
          joint: joint,
          label: left.label,
        );
      }
    }
    return series['$joint.left'] ?? series['$joint.right'];
  }
}

/// The rules for one exercise.
///
/// A rule reads a measurement the pipeline produced and says whether it falls
/// outside the pattern the exercise is taught with. Every rule names the
/// measurement and the threshold it compared, because a finding a coach cannot
/// check against the video is a finding he has to take on faith.
abstract class ExerciseFormEvaluator {
  const ExerciseFormEvaluator();

  List<FormIssue> evaluate(EvaluationContext ctx) => const <FormIssue>[];

  /// Codes for what went right, so the coach's message can open with something
  /// true rather than only corrections.
  List<String> positives(EvaluationContext ctx) => const <String>[];

  /// Codes for work worth doing that has no measured deviation.
  List<String> improvements(EvaluationContext ctx) => const <String>[];

  /// What this clip could not show, for this exercise.
  List<Limitation> limitations(EvaluationContext ctx) => const <Limitation>[];
}

/// Picks the rules for an exercise.
ExerciseFormEvaluator evaluatorFor(ExerciseKind kind) => switch (kind) {
      ExerciseKind.squat => const _SquatEvaluator(),
      ExerciseKind.bicepCurl => const _CurlEvaluator(),
      ExerciseKind.pushUp => const _PushUpEvaluator(),
      ExerciseKind.shoulderPress => const _ShoulderPressEvaluator(),
      ExerciseKind.lateralRaise => const _LateralRaiseEvaluator(),
      ExerciseKind.lunge => const _LungeEvaluator(),
      ExerciseKind.bentOverRow => const _RowEvaluator(),
      ExerciseKind.benchPress => const _BenchPressEvaluator(),
    };

FormIssue _issue({
  required String code,
  required IssueSeverity severity,
  required double confidence,
  required int timestampMs,
  double? measured,
  double? threshold,
  String? unit,
  List<int> landmarks = const <int>[],
  int? repetition,
  int? endMs,
}) =>
    FormIssue(
      code: code,
      severity: severity,
      confidence: confidence,
      timestampMs: timestampMs,
      endMs: endMs,
      measured: measured,
      threshold: threshold,
      unit: unit,
      landmarks: landmarks,
      repetition: repetition,
    );

const List<int> _kneeLandmarks = <int>[
  PoseLandmarkIndex.leftHip,
  PoseLandmarkIndex.leftKnee,
  PoseLandmarkIndex.leftAnkle,
];
const List<int> _elbowLandmarks = <int>[
  PoseLandmarkIndex.leftShoulder,
  PoseLandmarkIndex.leftElbow,
  PoseLandmarkIndex.leftWrist,
];
const List<int> _trunkLandmarks = <int>[
  PoseLandmarkIndex.leftShoulder,
  PoseLandmarkIndex.rightShoulder,
  PoseLandmarkIndex.leftHip,
  PoseLandmarkIndex.rightHip,
];

/// Squat: depth, forward lean, heel rise, and the tempo the set was done at.
class _SquatEvaluator extends ExerciseFormEvaluator {
  const _SquatEvaluator();

  /// A squat is taught to the point where the hip drops to about knee height,
  /// which reads as roughly 100 degrees of knee flexion or less at the bottom.
  /// Above that the rep stopped short. The two lines are deliberately wide
  /// apart: these are joint angles from one camera, not goniometer readings.
  static const double _shallowModerate = 105;
  static const double _shallowMajor = 120;

  /// More than this much forward lean at the bottom turns a squat into a
  /// good-morning, and is worth saying.
  static const double _leanModerate = 45;
  static const double _leanMajor = 60;

  /// A heel that lifts off is read as the heel landmark rising above the foot
  /// landmark by more than this fraction of the shin's length.
  static const double _heelLift = 0.12;

  @override
  List<FormIssue> evaluate(EvaluationContext ctx) {
    final issues = <FormIssue>[];
    final shallowReps = ctx.movement.repetitions
        .where((rep) => rep.minAngle > _shallowModerate)
        .toList(growable: false);
    if (ctx.movement.repetitions.isNotEmpty && shallowReps.isNotEmpty) {
      final worst = shallowReps.reduce((a, b) => a.minAngle < b.minAngle ? a : b);
      issues.add(_issue(
        code: 'squat_shallow_depth',
        severity: worst.minAngle > _shallowMajor ? IssueSeverity.major : IssueSeverity.moderate,
        confidence: ctx.confidenceFor('knee.left'),
        timestampMs: worst.turnMs,
        measured: worst.minAngle,
        threshold: _shallowModerate,
        unit: 'deg',
        landmarks: _kneeLandmarks,
        repetition: worst.index,
      ));
    }
    final trunk = ctx.seriesOf('trunk');
    if (trunk != null) {
      final worstLean = _maxAtRepTurns(trunk, ctx.movement.repetitions);
      if (worstLean != null && worstLean.$1 > _leanModerate) {
        issues.add(_issue(
          code: 'squat_forward_lean',
          severity: worstLean.$1 > _leanMajor ? IssueSeverity.major : IssueSeverity.moderate,
          confidence: ctx.confidenceFor('trunk'),
          timestampMs: worstLean.$2,
          measured: worstLean.$1,
          threshold: _leanModerate,
          unit: 'deg',
          landmarks: _trunkLandmarks,
        ));
      }
    }

    final heel = _heelLiftAt(ctx);
    if (heel != null) {
      issues.add(_issue(
        code: 'squat_heel_lift',
        severity: IssueSeverity.moderate,
        confidence: ctx.confidenceFor('knee.left') * 0.8,
        timestampMs: heel.$1,
        measured: heel.$2,
        threshold: _heelLift,
        unit: 'ratio',
        landmarks: <int>[
          PoseLandmarkIndex.leftHeel,
          PoseLandmarkIndex.leftFootIndex,
          PoseLandmarkIndex.leftKnee,
        ],
      ));
    }

    if (ctx.movement.tempo.meanEccentricMs > 0 && ctx.movement.tempo.meanEccentricMs < 700) {
      issues.add(_issue(
        code: 'tempo_fast_eccentric',
        severity: IssueSeverity.note,
        confidence: 0.9,
        timestampMs: ctx.movement.repetitions.first.startMs,
        measured: ctx.movement.tempo.meanEccentricMs / 1000,
        threshold: 0.7,
        unit: 's',
      ));
    }
    return issues;
  }

  @override
  List<String> positives(EvaluationContext ctx) {
    final codes = <String>[];
    final reps = ctx.movement.repetitions;
    if (reps.isEmpty) return codes;
    final deepest = reps.map((r) => r.minAngle).reduce(math.min);
    if (deepest <= _shallowModerate) codes.add('squat_depth_reached');
    final consistency = ctx.movement.tempo.consistency;
    if (consistency != null && consistency >= 0.8 && reps.length >= 3) {
      codes.add('tempo_consistent');
    }
    return codes;
  }

  @override
  List<String> improvements(EvaluationContext ctx) => <String>[
        if (ctx.view.view != CameraView.front) 'squat_check_front_view',
      ];

  @override
  List<Limitation> limitations(EvaluationContext ctx) => <Limitation>[
        if (ctx.view.view != CameraView.front)
          const Limitation(
            code: 'knee_alignment_needs_front_view',
            detail: 'front',
          ),
      ];

  /// The lean at each rep's turn, worst first.
  (double, int)? _maxAtRepTurns(JointAngleSeries trunk, List<DetectedRepetition> reps) {
    (double, int)? worst;
    for (final rep in reps) {
      final sample = trunk.nearest(rep.turnMs);
      if (sample == null) continue;
      if (worst == null || sample.degrees > worst.$1) {
        worst = (sample.degrees, sample.timestampMs);
      }
    }
    return worst;
  }

  /// The heel rising above the toe, relative to the shin's length.
  (int, double)? _heelLiftAt(EvaluationContext ctx) {
    final worst = ctx.heelLift?.worst;
    if (worst == null || worst.ratio <= _heelLift) return null;
    return (worst.timestampMs, worst.ratio);
  }
}

/// Bicep curl: how far the elbow folded, how far it opened again, and whether
/// the body helped.
class _CurlEvaluator extends ExerciseFormEvaluator {
  const _CurlEvaluator();

  /// A curl is taught to bring the hand up to about 50 degrees of elbow flexion
  /// or less at the top.
  static const double _incompleteTop = 60;

  /// And to open back to nearly straight: more than this left at the bottom is
  /// a partial range.
  static const double _partialBottom = 140;

  /// The torso should not swing more than this across the set.
  static const double _swing = 12;

  @override
  List<FormIssue> evaluate(EvaluationContext ctx) {
    final issues = <FormIssue>[];
    final elbow = ctx.sideAware('elbow');
    if (elbow == null) return issues;
    final reps = ctx.movement.repetitions;

    for (final rep in reps) {
      if (rep.minAngle > _incompleteTop) {
        issues.add(_issue(
          code: 'curl_incomplete_top',
          severity: IssueSeverity.moderate,
          confidence: ctx.confidenceFor('elbow.left'),
          timestampMs: rep.turnMs,
          measured: rep.minAngle,
          threshold: _incompleteTop,
          unit: 'deg',
          landmarks: _elbowLandmarks,
          repetition: rep.index,
        ));
        break;
      }
    }
    for (final rep in reps) {
      if (rep.maxAngle < _partialBottom) {
        issues.add(_issue(
          code: 'curl_partial_bottom',
          severity: IssueSeverity.note,
          confidence: ctx.confidenceFor('elbow.left'),
          timestampMs: rep.startMs,
          measured: rep.maxAngle,
          threshold: _partialBottom,
          unit: 'deg',
          landmarks: _elbowLandmarks,
          repetition: rep.index,
        ));
        break;
      }
    }

    final trunk = ctx.seriesOf('trunk');
    final summary = trunk?.summarize();
    if (summary != null && summary.rangeOfMotion > _swing) {
      issues.add(_issue(
        code: 'curl_body_swing',
        severity: IssueSeverity.moderate,
        confidence: ctx.confidenceFor('trunk'),
        timestampMs: summary.atMinMs,
        measured: summary.rangeOfMotion,
        threshold: _swing,
        unit: 'deg',
        landmarks: _trunkLandmarks,
      ));
    }
    return issues;
  }

  @override
  List<String> positives(EvaluationContext ctx) {
    final reps = ctx.movement.repetitions;
    if (reps.isEmpty) return const <String>[];
    if (reps.every((r) => r.minAngle <= _incompleteTop)) {
      return const <String>['curl_full_flexion'];
    }
    return const <String>[];
  }
}

/// Push-up: elbow depth, and whether the body held its line.
class _PushUpEvaluator extends ExerciseFormEvaluator {
  const _PushUpEvaluator();

  /// Chest-to-floor depth reads as roughly 90-100 degrees of elbow flexion.
  static const double _shallow = 105;

  /// The hip should stay within this many degrees of a straight line through
  /// shoulder, hip and ankle.
  static const double _bodyLineSag = 25;

  @override
  List<FormIssue> evaluate(EvaluationContext ctx) {
    final issues = <FormIssue>[];
    final reps = ctx.movement.repetitions;
    for (final rep in reps) {
      if (rep.minAngle > _shallow) {
        issues.add(_issue(
          code: 'pushup_shallow_depth',
          severity: IssueSeverity.moderate,
          confidence: ctx.confidenceFor('elbow.left'),
          timestampMs: rep.turnMs,
          measured: rep.minAngle,
          threshold: _shallow,
          unit: 'deg',
          landmarks: _elbowLandmarks,
          repetition: rep.index,
        ));
        break;
      }
    }

    final line = ctx.seriesOf('bodyLine.left') ?? ctx.seriesOf('bodyLine.right');
    final summary = line?.summarize();
    if (summary != null) {
      final sag = 180 - summary.minDegrees;
      if (sag > _bodyLineSag) {
        issues.add(_issue(
          code: 'pushup_hips_sag',
          severity: sag > _bodyLineSag * 1.6 ? IssueSeverity.major : IssueSeverity.moderate,
          confidence: ctx.confidenceFor('bodyLine.left'),
          timestampMs: summary.atMinMs,
          measured: sag,
          threshold: _bodyLineSag,
          unit: 'deg',
          landmarks: <int>[
            PoseLandmarkIndex.leftShoulder,
            PoseLandmarkIndex.leftHip,
            PoseLandmarkIndex.leftAnkle,
          ],
        ));
      }
    }
    return issues;
  }

  @override
  List<String> positives(EvaluationContext ctx) {
    final line = ctx.seriesOf('bodyLine.left')?.summarize();
    if (line == null) return const <String>[];
    return <String>[
      if (180 - line.minDegrees <= _bodyLineSag) 'pushup_body_line_held',
    ];
  }
}

/// Shoulder press: lockout at the top, depth at the bottom, and a torso that
/// does not turn the press into a lean-back.
class _ShoulderPressEvaluator extends ExerciseFormEvaluator {
  const _ShoulderPressEvaluator();

  static const double _lockout = 160;
  static const double _bottomRange = 85;
  static const double _torsoChange = 15;

  @override
  List<FormIssue> evaluate(EvaluationContext ctx) {
    final issues = <FormIssue>[];
    final reps = ctx.movement.repetitions;
    for (final rep in reps) {
      if (rep.maxAngle < _lockout) {
        issues.add(_issue(
          code: 'press_incomplete_lockout',
          severity: IssueSeverity.moderate,
          confidence: ctx.confidenceFor('elbow.left'),
          timestampMs: rep.endMs,
          measured: rep.maxAngle,
          threshold: _lockout,
          unit: 'deg',
          landmarks: _elbowLandmarks,
          repetition: rep.index,
        ));
        break;
      }
    }
    for (final rep in reps) {
      if (rep.minAngle > _bottomRange) {
        issues.add(_issue(
          code: 'press_short_range',
          severity: IssueSeverity.note,
          confidence: ctx.confidenceFor('elbow.left'),
          timestampMs: rep.turnMs,
          measured: rep.minAngle,
          threshold: _bottomRange,
          unit: 'deg',
          landmarks: _elbowLandmarks,
          repetition: rep.index,
        ));
        break;
      }
    }
    final trunk = ctx.seriesOf('trunk')?.summarize();
    if (trunk != null && trunk.rangeOfMotion > _torsoChange) {
      issues.add(_issue(
        code: 'press_torso_arch',
        severity: IssueSeverity.moderate,
        confidence: ctx.confidenceFor('trunk'),
        timestampMs: trunk.atMinMs,
        measured: trunk.rangeOfMotion,
        threshold: _torsoChange,
        unit: 'deg',
        landmarks: _trunkLandmarks,
      ));
    }
    return issues;
  }
}

/// Lateral raise: how high the arms came, and whether the elbows stayed soft.
class _LateralRaiseEvaluator extends ExerciseFormEvaluator {
  const _LateralRaiseEvaluator();

  /// The arms should reach shoulder height: about 80 degrees of abduction.
  static const double _height = 75;

  /// Above this the arms went past shoulder height, which most coaching cues
  /// for this movement avoid.
  static const double _tooHigh = 110;

  /// The elbow should stay softly bent, not locked and not folded.
  static const double _elbowMin = 140;

  static const double _swing = 10;

  @override
  List<FormIssue> evaluate(EvaluationContext ctx) {
    final issues = <FormIssue>[];
    final reps = ctx.movement.repetitions;
    if (reps.isEmpty) return issues;
    final highest = reps.map((r) => r.maxAngle).reduce(math.max);
    final lowestTurn = reps.reduce((a, b) => a.maxAngle < b.maxAngle ? a : b);
    if (highest < _height) {
      issues.add(_issue(
        code: 'lateral_raise_below_shoulder',
        severity: IssueSeverity.moderate,
        confidence: ctx.confidenceFor('shoulderAbduction.left'),
        timestampMs: lowestTurn.turnMs,
        measured: highest,
        threshold: _height,
        unit: 'deg',
        landmarks: _elbowLandmarks,
      ));
    } else if (highest > _tooHigh) {
      issues.add(_issue(
        code: 'lateral_raise_above_shoulder',
        severity: IssueSeverity.note,
        confidence: ctx.confidenceFor('shoulderAbduction.left'),
        timestampMs: lowestTurn.turnMs,
        measured: highest,
        threshold: _tooHigh,
        unit: 'deg',
        landmarks: _elbowLandmarks,
      ));
    }

    final elbow = ctx.sideAware('elbow')?.summarize();
    if (elbow != null && elbow.minDegrees < _elbowMin) {
      issues.add(_issue(
        code: 'lateral_raise_elbow_bend',
        severity: IssueSeverity.note,
        confidence: ctx.confidenceFor('elbow.left'),
        timestampMs: elbow.atMinMs,
        measured: elbow.minDegrees,
        threshold: _elbowMin,
        unit: 'deg',
        landmarks: _elbowLandmarks,
      ));
    }

    final trunk = ctx.seriesOf('trunk')?.summarize();
    if (trunk != null && trunk.rangeOfMotion > _swing) {
      issues.add(_issue(
        code: 'lateral_raise_body_swing',
        severity: IssueSeverity.moderate,
        confidence: ctx.confidenceFor('trunk'),
        timestampMs: trunk.atMinMs,
        measured: trunk.rangeOfMotion,
        threshold: _swing,
        unit: 'deg',
        landmarks: _trunkLandmarks,
      ));
    }
    return issues;
  }

  @override
  List<String> positives(EvaluationContext ctx) {
    final reps = ctx.movement.repetitions;
    if (reps.isEmpty) return const <String>[];
    final highest = reps.map((r) => r.maxAngle).reduce(math.max);
    return <String>[if (highest >= _height) 'lateral_raise_height_reached'];
  }
}

/// Lunge: front knee depth, torso upright, and the same depth on both legs.
class _LungeEvaluator extends ExerciseFormEvaluator {
  const _LungeEvaluator();

  static const double _shallow = 110;
  static const double _tooDeep = 65;
  static const double _lean = 30;

  @override
  List<FormIssue> evaluate(EvaluationContext ctx) {
    final issues = <FormIssue>[];
    final reps = ctx.movement.repetitions;
    for (final rep in reps) {
      if (rep.minAngle > _shallow) {
        issues.add(_issue(
          code: 'lunge_shallow',
          severity: IssueSeverity.moderate,
          confidence: ctx.confidenceFor('knee.left'),
          timestampMs: rep.turnMs,
          measured: rep.minAngle,
          threshold: _shallow,
          unit: 'deg',
          landmarks: _kneeLandmarks,
          repetition: rep.index,
        ));
        break;
      }
      if (rep.minAngle < _tooDeep) {
        issues.add(_issue(
          code: 'lunge_very_deep',
          severity: IssueSeverity.note,
          confidence: ctx.confidenceFor('knee.left'),
          timestampMs: rep.turnMs,
          measured: rep.minAngle,
          threshold: _tooDeep,
          unit: 'deg',
          landmarks: _kneeLandmarks,
          repetition: rep.index,
        ));
        break;
      }
    }
    final trunk = ctx.seriesOf('trunk');
    final worst = _worstTrunk(trunk, reps);
    if (worst != null && worst.$1 > _lean) {
      issues.add(_issue(
        code: 'lunge_forward_lean',
        severity: IssueSeverity.moderate,
        confidence: ctx.confidenceFor('trunk'),
        timestampMs: worst.$2,
        measured: worst.$1,
        threshold: _lean,
        unit: 'deg',
        landmarks: _trunkLandmarks,
      ));
    }
    return issues;
  }

  @override
  List<Limitation> limitations(EvaluationContext ctx) => <Limitation>[
        if (ctx.view.view != CameraView.front)
          const Limitation(code: 'lunge_knee_tracking_needs_front_view', detail: 'front'),
      ];

  (double, int)? _worstTrunk(JointAngleSeries? trunk, List<DetectedRepetition> reps) {
    if (trunk == null) return null;
    (double, int)? worst;
    for (final rep in reps) {
      final sample = trunk.nearest(rep.turnMs);
      if (sample == null) continue;
      if (worst == null || sample.degrees > worst.$1) worst = (sample.degrees, sample.timestampMs);
    }
    return worst;
  }
}

/// Bent-over row: the hinge angle, whether it held, and how far the elbow
/// travelled.
class _RowEvaluator extends ExerciseFormEvaluator {
  const _RowEvaluator();

  /// A bent-over row is taught with the torso between about 30 and 70 degrees
  /// from upright.
  static const double _minHinge = 25;
  static const double _maxHinge = 80;

  /// The torso should hold its angle: more than this across the set is body
  /// English.
  static const double _drift = 12;

  static const double _shortPull = 70;

  @override
  List<FormIssue> evaluate(EvaluationContext ctx) {
    final issues = <FormIssue>[];
    final trunk = ctx.seriesOf('trunk');
    final summary = trunk?.summarize();
    if (summary != null) {
      if (summary.meanDegrees < _minHinge) {
        issues.add(_issue(
          code: 'row_not_hinged',
          severity: IssueSeverity.moderate,
          confidence: ctx.confidenceFor('trunk'),
          timestampMs: summary.atMinMs,
          measured: summary.meanDegrees,
          threshold: _minHinge,
          unit: 'deg',
          landmarks: _trunkLandmarks,
        ));
      } else if (summary.meanDegrees > _maxHinge) {
        issues.add(_issue(
          code: 'row_torso_too_high',
          severity: IssueSeverity.note,
          confidence: ctx.confidenceFor('trunk'),
          timestampMs: summary.atMinMs,
          measured: summary.meanDegrees,
          threshold: _maxHinge,
          unit: 'deg',
          landmarks: _trunkLandmarks,
        ));
      }
      if (summary.rangeOfMotion > _drift) {
        issues.add(_issue(
          code: 'row_torso_drift',
          severity: IssueSeverity.moderate,
          confidence: ctx.confidenceFor('trunk'),
          timestampMs: summary.atMinMs,
          measured: summary.rangeOfMotion,
          threshold: _drift,
          unit: 'deg',
          landmarks: _trunkLandmarks,
        ));
      }
    }
    final reps = ctx.movement.repetitions;
    for (final rep in reps) {
      if (rep.maxAngle - rep.minAngle < _shortPull) {
        issues.add(_issue(
          code: 'row_short_pull',
          severity: IssueSeverity.note,
          confidence: ctx.confidenceFor('elbow.left'),
          timestampMs: rep.turnMs,
          measured: rep.maxAngle - rep.minAngle,
          threshold: _shortPull,
          unit: 'deg',
          landmarks: _elbowLandmarks,
          repetition: rep.index,
        ));
        break;
      }
    }
    return issues;
  }
}

/// Bench press: the one exercise where the body landmarks are not enough.
///
/// The bar is the thing being pressed and the thing that goes wrong; a pose model
/// that only sees the lifter cannot see it, cannot see the grip, and cannot see
/// the bar's path over the chest. So this evaluator reports what it can measure
/// - elbow range and tempo - and states plainly that the bar was not observed,
/// instead of inferring a form verdict from wrists that are hidden behind a bar.
class _BenchPressEvaluator extends ExerciseFormEvaluator {
  const _BenchPressEvaluator();

  static const double _lockout = 150;
  static const double _depth = 100;

  @override
  List<FormIssue> evaluate(EvaluationContext ctx) {
    final issues = <FormIssue>[];
    final reps = ctx.movement.repetitions;
    for (final rep in reps) {
      if (rep.maxAngle < _lockout) {
        issues.add(_issue(
          code: 'bench_incomplete_lockout',
          severity: IssueSeverity.note,
          confidence: ctx.confidenceFor('elbow.left') * 0.7,
          timestampMs: rep.endMs,
          measured: rep.maxAngle,
          threshold: _lockout,
          unit: 'deg',
          landmarks: _elbowLandmarks,
          repetition: rep.index,
        ));
        break;
      }
      if (rep.minAngle > _depth) {
        issues.add(_issue(
          code: 'bench_shallow_depth',
          severity: IssueSeverity.note,
          confidence: ctx.confidenceFor('elbow.left') * 0.7,
          timestampMs: rep.turnMs,
          measured: rep.minAngle,
          threshold: _depth,
          unit: 'deg',
          landmarks: _elbowLandmarks,
          repetition: rep.index,
        ));
        break;
      }
    }
    return issues;
  }

  @override
  List<Limitation> limitations(EvaluationContext ctx) => const <Limitation>[
        Limitation(code: 'bench_bar_not_observed', detail: 'barbell'),
      ];
}
