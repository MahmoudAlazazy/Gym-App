import 'dart:math' as math;

import '../analysis_report.dart';
import '../pattern.dart';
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

  final PatternSpec spec;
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
abstract class PatternFormEvaluator {
  const PatternFormEvaluator();

  List<FormIssue> evaluate(EvaluationContext ctx) => const <FormIssue>[];

  /// Codes for what went right, so the coach's message can open with something
  /// true rather than only corrections.
  List<String> positives(EvaluationContext ctx) => const <String>[];

  /// Codes for work worth doing that has no measured deviation.
  List<String> improvements(EvaluationContext ctx) => const <String>[];

  /// What this clip could not show, for this exercise.
  List<Limitation> limitations(EvaluationContext ctx) => const <Limitation>[];
}

/// Picks the rules for a movement pattern.
///
/// Every pattern in the catalogue has a rule set, including the generic pass: an
/// exercise this build cannot name a pattern for is still measured, and its
/// findings are labelled general rather than specific.
PatternFormEvaluator evaluatorFor(MovementPattern pattern) => switch (pattern) {
      MovementPattern.squat => const _SquatEvaluator(),
      MovementPattern.lunge => const _LungeEvaluator(),
      MovementPattern.hinge => const _HingeEvaluator(),
      MovementPattern.curl => const _CurlEvaluator(),
      MovementPattern.horizontalPush => const _PushUpEvaluator(),
      MovementPattern.benchPress => const _BenchPressEvaluator(),
      MovementPattern.verticalPush => const _ShoulderPressEvaluator(),
      MovementPattern.raise => const _LateralRaiseEvaluator(),
      MovementPattern.horizontalPull => const _RowEvaluator(),
      MovementPattern.verticalPull => const _VerticalPullEvaluator(),
      MovementPattern.core => const _CoreEvaluator(),
      MovementPattern.calf => const _CalfEvaluator(),
      MovementPattern.carry => const _CarryEvaluator(),
      MovementPattern.rotation => const _RotationEvaluator(),
      MovementPattern.elbowExtension => const _ElbowExtensionEvaluator(),
      MovementPattern.plyometric => const _PlyometricEvaluator(),
      MovementPattern.hold => const _HoldEvaluator(),
      MovementPattern.generic => const _GenericEvaluator(),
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
class _SquatEvaluator extends PatternFormEvaluator {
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
class _CurlEvaluator extends PatternFormEvaluator {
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
class _PushUpEvaluator extends PatternFormEvaluator {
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
class _ShoulderPressEvaluator extends PatternFormEvaluator {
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
class _LateralRaiseEvaluator extends PatternFormEvaluator {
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
class _LungeEvaluator extends PatternFormEvaluator {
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
class _RowEvaluator extends PatternFormEvaluator {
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
class _BenchPressEvaluator extends PatternFormEvaluator {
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

/// Triceps work: the elbow should straighten fully and stay put while it does.
class _ElbowExtensionEvaluator extends PatternFormEvaluator {
  const _ElbowExtensionEvaluator();

  /// A finished extension reads as a nearly straight arm.
  static const double _lockout = 160;

  /// Anything short of this at the start is a partial range, not a rep.
  static const double _shortRange = 100;

  /// The torso should not help the elbow straighten.
  static const double _swing = 15;

  @override
  List<FormIssue> evaluate(EvaluationContext ctx) {
    final issues = <FormIssue>[];
    final reps = ctx.movement.repetitions;
    for (final rep in reps) {
      if (rep.maxAngle < _lockout) {
        issues.add(_issue(
          code: 'triceps_incomplete_lockout',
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
      if (rep.minAngle > _shortRange) {
        issues.add(_issue(
          code: 'triceps_short_range',
          severity: IssueSeverity.note,
          confidence: ctx.confidenceFor('elbow.left'),
          timestampMs: rep.turnMs,
          measured: rep.minAngle,
          threshold: _shortRange,
          unit: 'deg',
          landmarks: _elbowLandmarks,
          repetition: rep.index,
        ));
        break;
      }
    }
    final trunk = ctx.seriesOf('trunk')?.summarize();
    if (trunk != null && trunk.rangeOfMotion > _swing) {
      issues.add(_issue(
        code: 'triceps_body_swing',
        severity: IssueSeverity.note,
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
    final consistency = ctx.movement.tempo.consistency;
    return <String>[
      if (reps.every((rep) => rep.maxAngle >= _lockout)) 'triceps_locked_out',
      if (consistency != null && consistency >= 0.8 && reps.length >= 3) 'tempo_consistent',
    ];
  }
}

/// Hinge: a deadlift, a good morning, a swing. The torso tips forward and the
/// hips travel back; the knees stay soft rather than doing the work.
class _HingeEvaluator extends PatternFormEvaluator {
  const _HingeEvaluator();

  /// At the bottom of a hinge the torso is well past upright.
  static const double _hinged = 25;

  /// A hip angle this open at the bottom is a rep that stopped high.
  static const double _shallow = 100;

  /// The torso swinging through the set, rather than holding its angle.
  static const double _drift = 25;

  @override
  List<FormIssue> evaluate(EvaluationContext ctx) {
    final issues = <FormIssue>[];
    final trunk = ctx.seriesOf('trunk');
    final reps = ctx.movement.repetitions;

    if (trunk != null && reps.isNotEmpty) {
      (double, int)? shallowest;
      for (final rep in reps) {
        final sample = trunk.nearest(rep.turnMs);
        if (sample == null) continue;
        if (shallowest == null || sample.degrees < shallowest.$1) {
          shallowest = (sample.degrees, sample.timestampMs);
        }
      }
      if (shallowest != null && shallowest.$1 < _hinged) {
        issues.add(_issue(
          code: 'hinge_not_hinged',
          severity: IssueSeverity.moderate,
          confidence: ctx.confidenceFor('trunk'),
          timestampMs: shallowest.$2,
          measured: shallowest.$1,
          threshold: _hinged,
          unit: 'deg',
          landmarks: _trunkLandmarks,
        ));
      }
    }

    for (final rep in reps) {
      if (rep.minAngle > _shallow) {
        issues.add(_issue(
          code: 'hinge_shallow',
          severity: IssueSeverity.note,
          confidence: ctx.confidenceFor('hip.left'),
          timestampMs: rep.turnMs,
          measured: rep.minAngle,
          threshold: _shallow,
          unit: 'deg',
          landmarks: <int>[
            PoseLandmarkIndex.leftShoulder,
            PoseLandmarkIndex.leftHip,
            PoseLandmarkIndex.leftKnee,
          ],
          repetition: rep.index,
        ));
        break;
      }
    }

    final knee = ctx.sideAware('knee')?.summarize();
    if (knee != null && knee.rangeOfMotion > 35) {
      issues.add(_issue(
        code: 'hinge_knee_dominant',
        severity: IssueSeverity.note,
        confidence: ctx.confidenceFor('knee.left'),
        timestampMs: knee.atMinMs,
        measured: knee.rangeOfMotion,
        threshold: 35,
        unit: 'deg',
        landmarks: _kneeLandmarks,
      ));
    }

    final trunkSummary = trunk?.summarize();
    if (trunkSummary != null && reps.length >= 2 && trunkSummary.rangeOfMotion > _drift) {
      issues.add(_issue(
        code: 'hinge_torso_drift',
        severity: IssueSeverity.note,
        confidence: ctx.confidenceFor('trunk'),
        timestampMs: trunkSummary.atMinMs,
        measured: trunkSummary.rangeOfMotion,
        threshold: _drift,
        unit: 'deg',
        landmarks: _trunkLandmarks,
      ));
    }
    return issues;
  }

  @override
  List<String> positives(EvaluationContext ctx) {
    final reps = ctx.movement.repetitions;
    final trunk = ctx.seriesOf('trunk');
    if (reps.isEmpty || trunk == null) return const <String>[];
    var hingedEveryRep = true;
    for (final rep in reps) {
      final sample = trunk.nearest(rep.turnMs);
      if (sample == null || sample.degrees < _hinged) {
        hingedEveryRep = false;
        break;
      }
    }
    final consistency = ctx.movement.tempo.consistency;
    return <String>[
      if (hingedEveryRep) 'hinge_hinged_every_rep',
      if (consistency != null && consistency >= 0.8 && reps.length >= 3) 'tempo_consistent',
    ];
  }
}

/// A pull-down or a pull-up: the elbow folds to bring the body or the handle
/// down, and opens all the way at the top.
class _VerticalPullEvaluator extends PatternFormEvaluator {
  const _VerticalPullEvaluator();

  static const double _shortPull = 70;
  static const double _fullExtension = 150;
  static const double _swing = 15;

  @override
  List<FormIssue> evaluate(EvaluationContext ctx) {
    final issues = <FormIssue>[];
    final reps = ctx.movement.repetitions;
    for (final rep in reps) {
      if (rep.minAngle > _shortPull) {
        issues.add(_issue(
          code: 'pulldown_short_pull',
          severity: IssueSeverity.moderate,
          confidence: ctx.confidenceFor('elbow.left'),
          timestampMs: rep.turnMs,
          measured: rep.minAngle,
          threshold: _shortPull,
          unit: 'deg',
          landmarks: _elbowLandmarks,
          repetition: rep.index,
        ));
        break;
      }
    }
    for (final rep in reps) {
      if (rep.maxAngle < _fullExtension) {
        issues.add(_issue(
          code: 'pulldown_incomplete_extension',
          severity: IssueSeverity.note,
          confidence: ctx.confidenceFor('elbow.left'),
          timestampMs: rep.startMs,
          measured: rep.maxAngle,
          threshold: _fullExtension,
          unit: 'deg',
          landmarks: _elbowLandmarks,
          repetition: rep.index,
        ));
        break;
      }
    }
    final trunk = ctx.seriesOf('trunk')?.summarize();
    if (trunk != null && trunk.rangeOfMotion > _swing) {
      issues.add(_issue(
        code: 'pulldown_body_swing',
        severity: IssueSeverity.note,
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
    return <String>[
      if (reps.every((rep) => rep.minAngle <= _shortPull)) 'pulldown_full_range',
    ];
  }
}

/// Core work: crunches, leg raises, knee raises. The trunk curls and comes back;
/// a rep that barely moves is the thing to say.
class _CoreEvaluator extends PatternFormEvaluator {
  const _CoreEvaluator();

  static const double _shortRange = 100;
  static const double _rush = 500;

  @override
  List<FormIssue> evaluate(EvaluationContext ctx) {
    final issues = <FormIssue>[];
    final reps = ctx.movement.repetitions;
    for (final rep in reps) {
      if (rep.minAngle > _shortRange) {
        issues.add(_issue(
          code: 'core_short_range',
          severity: IssueSeverity.moderate,
          confidence: ctx.confidenceFor('hip.left'),
          timestampMs: rep.turnMs,
          measured: rep.minAngle,
          threshold: _shortRange,
          unit: 'deg',
          landmarks: <int>[
            PoseLandmarkIndex.leftShoulder,
            PoseLandmarkIndex.leftHip,
            PoseLandmarkIndex.leftKnee,
          ],
          repetition: rep.index,
        ));
        break;
      }
    }
    final tempo = ctx.movement.tempo;
    if (tempo.meanRepMs > 0 && tempo.meanRepMs < _rush) {
      issues.add(_issue(
        code: 'core_rushed',
        severity: IssueSeverity.note,
        confidence: 0.9,
        timestampMs: reps.isEmpty ? 0 : reps.first.startMs,
        measured: tempo.meanRepMs / 1000,
        threshold: _rush / 1000,
        unit: 's',
      ));
    }
    return issues;
  }

  @override
  List<String> positives(EvaluationContext ctx) {
    final reps = ctx.movement.repetitions;
    if (reps.isEmpty) return const <String>[];
    return <String>[
      if (reps.every((rep) => rep.minAngle <= _shortRange)) 'core_full_range',
      if (ctx.movement.tempo.meanRepMs >= _rush) 'core_controlled',
    ];
  }
}

/// Calf raises: the heel travels, the knee stays put.
class _CalfEvaluator extends PatternFormEvaluator {
  const _CalfEvaluator();

  static const double _fullRange = 20;
  static const double _kneeBend = 12;
  static const double _bouncing = 600;

  @override
  List<FormIssue> evaluate(EvaluationContext ctx) {
    final issues = <FormIssue>[];
    final reps = ctx.movement.repetitions;
    for (final rep in reps) {
      if (rep.rangeOfMotion < _fullRange) {
        issues.add(_issue(
          code: 'calf_partial_range',
          severity: IssueSeverity.note,
          confidence: ctx.confidenceFor('ankle.left'),
          timestampMs: rep.turnMs,
          measured: rep.rangeOfMotion,
          threshold: _fullRange,
          unit: 'deg',
          landmarks: <int>[
            PoseLandmarkIndex.leftKnee,
            PoseLandmarkIndex.leftAnkle,
            PoseLandmarkIndex.leftFootIndex,
          ],
          repetition: rep.index,
        ));
        break;
      }
    }
    final knee = ctx.sideAware('knee')?.summarize();
    if (knee != null && knee.rangeOfMotion > _kneeBend) {
      issues.add(_issue(
        code: 'calf_knee_bend',
        severity: IssueSeverity.note,
        confidence: ctx.confidenceFor('knee.left'),
        timestampMs: knee.atMinMs,
        measured: knee.rangeOfMotion,
        threshold: _kneeBend,
        unit: 'deg',
        landmarks: _kneeLandmarks,
      ));
    }
    if (ctx.movement.tempo.meanRepMs > 0 && ctx.movement.tempo.meanRepMs < _bouncing) {
      issues.add(_issue(
        code: 'calf_bouncing',
        severity: IssueSeverity.note,
        confidence: 0.9,
        timestampMs: reps.isEmpty ? 0 : reps.first.startMs,
        measured: ctx.movement.tempo.meanRepMs / 1000,
        threshold: _bouncing / 1000,
        unit: 's',
      ));
    }
    return issues;
  }

  @override
  List<String> positives(EvaluationContext ctx) {
    final reps = ctx.movement.repetitions;
    if (reps.isEmpty) return const <String>[];
    return <String>[
      if (reps.every((rep) => rep.rangeOfMotion >= _fullRange)) 'calf_full_range',
    ];
  }
}

/// Carries: a walk with a load. The torso stays tall, the knees stay soft, and
/// the weight itself is never visible to the camera.
class _CarryEvaluator extends PatternFormEvaluator {
  const _CarryEvaluator();

  static const double _lean = 20;
  static const double _squatting = 25;

  @override
  List<FormIssue> evaluate(EvaluationContext ctx) {
    final issues = <FormIssue>[];
    final trunk = ctx.seriesOf('trunk')?.summarize();
    if (trunk != null && trunk.meanDegrees > _lean) {
      issues.add(_issue(
        code: 'carry_leaning',
        severity: IssueSeverity.moderate,
        confidence: ctx.confidenceFor('trunk'),
        timestampMs: trunk.atMinMs,
        measured: trunk.meanDegrees,
        threshold: _lean,
        unit: 'deg',
        landmarks: _trunkLandmarks,
      ));
    }
    final knee = ctx.sideAware('knee')?.summarize();
    if (knee != null && knee.rangeOfMotion > _squatting) {
      issues.add(_issue(
        code: 'carry_squatting',
        severity: IssueSeverity.note,
        confidence: ctx.confidenceFor('knee.left'),
        timestampMs: knee.atMinMs,
        measured: knee.rangeOfMotion,
        threshold: _squatting,
        unit: 'deg',
        landmarks: _kneeLandmarks,
      ));
    }
    return issues;
  }

  @override
  List<String> positives(EvaluationContext ctx) {
    final trunk = ctx.seriesOf('trunk')?.summarize();
    if (trunk == null) return const <String>[];
    return <String>[if (trunk.meanDegrees <= _lean) 'carry_tall'];
  }

  @override
  List<Limitation> limitations(EvaluationContext ctx) => const <Limitation>[
        Limitation(code: 'carry_load_not_observed'),
      ];
}

/// Rotation: a chop, a twist, a Pallof press. The rotation itself is out of
/// reach of a single camera, and the report says so rather than pretending.
class _RotationEvaluator extends PatternFormEvaluator {
  const _RotationEvaluator();

  static const double _drift = 15;

  @override
  List<FormIssue> evaluate(EvaluationContext ctx) {
    final trunk = ctx.seriesOf('trunk')?.summarize();
    if (trunk == null || trunk.rangeOfMotion <= _drift) return const <FormIssue>[];
    return <FormIssue>[
      _issue(
        code: 'rotation_torso_drift',
        severity: IssueSeverity.note,
        confidence: ctx.confidenceFor('trunk'),
        timestampMs: trunk.atMinMs,
        measured: trunk.rangeOfMotion,
        threshold: _drift,
        unit: 'deg',
        landmarks: _trunkLandmarks,
      ),
    ];
  }

  @override
  List<String> positives(EvaluationContext ctx) {
    final consistency = ctx.movement.tempo.consistency;
    if (consistency == null) return const <String>[];
    return <String>[if (consistency >= 0.8) 'rotation_controlled'];
  }

  @override
  List<Limitation> limitations(EvaluationContext ctx) => const <Limitation>[
        Limitation(code: 'rotation_not_measured'),
      ];
}

/// Plyometric work: a jump, a hop, a burpee. The knee bend on landing is the
/// thing a camera can see; the impact is not.
class _PlyometricEvaluator extends PatternFormEvaluator {
  const _PlyometricEvaluator();

  static const double _softLanding = 60;
  static const double _stiff = 30;

  @override
  List<FormIssue> evaluate(EvaluationContext ctx) {
    final issues = <FormIssue>[];
    for (final rep in ctx.movement.repetitions) {
      if (rep.minAngle > _softLanding && rep.minAngle < 175) {
        issues.add(_issue(
          code: 'jump_stiff_landing',
          severity: IssueSeverity.note,
          confidence: ctx.confidenceFor('knee.left'),
          timestampMs: rep.turnMs,
          measured: rep.minAngle,
          threshold: _softLanding,
          unit: 'deg',
          landmarks: _kneeLandmarks,
          repetition: rep.index,
        ));
        break;
      }
    }
    final knee = ctx.sideAware('knee')?.summarize();
    if (knee != null && knee.rangeOfMotion > 0 && knee.rangeOfMotion < _stiff) {
      issues.add(_issue(
        code: 'jump_shallow',
        severity: IssueSeverity.note,
        confidence: ctx.confidenceFor('knee.left'),
        timestampMs: knee.atMinMs,
        measured: knee.rangeOfMotion,
        threshold: _stiff,
        unit: 'deg',
        landmarks: _kneeLandmarks,
      ));
    }
    return issues;
  }

  @override
  List<Limitation> limitations(EvaluationContext ctx) => const <Limitation>[
        Limitation(code: 'jump_impact_not_measured'),
      ];
}

/// A position held: a plank, a wall sit, a yoga pose. There are no repetitions
/// here, and the useful things to say are whether the body stayed still and
/// whether it held its line.
class _HoldEvaluator extends PatternFormEvaluator {
  const _HoldEvaluator();

  static const double _still = 25;
  static const double _shortHold = 10;
  static const double _sag = 25;

  @override
  List<FormIssue> evaluate(EvaluationContext ctx) {
    final issues = <FormIssue>[];
    final trunk = ctx.seriesOf('trunk')?.summarize();
    if (trunk != null && trunk.rangeOfMotion > _still) {
      issues.add(_issue(
        code: 'hold_not_steady',
        severity: IssueSeverity.moderate,
        confidence: ctx.confidenceFor('trunk'),
        timestampMs: trunk.atMinMs,
        measured: trunk.rangeOfMotion,
        threshold: _still,
        unit: 'deg',
        landmarks: _trunkLandmarks,
      ));
    }
    final line = (ctx.seriesOf('bodyLine.left') ?? ctx.seriesOf('bodyLine.right'))?.summarize();
    if (line != null) {
      final sag = 180 - line.minDegrees;
      if (sag > _sag) {
        issues.add(_issue(
          code: 'hold_hips_sag',
          severity: IssueSeverity.note,
          confidence: ctx.confidenceFor('bodyLine.left'),
          timestampMs: line.atMinMs,
          measured: sag,
          threshold: _sag,
          unit: 'deg',
          landmarks: <int>[
            PoseLandmarkIndex.leftShoulder,
            PoseLandmarkIndex.leftHip,
            PoseLandmarkIndex.leftAnkle,
          ],
        ));
      }
    }
    final seconds = ctx.clipDuration.inMilliseconds / 1000;
    if (seconds < _shortHold) {
      issues.add(_issue(
        code: 'hold_short',
        severity: IssueSeverity.note,
        confidence: 0.9,
        timestampMs: 0,
        measured: seconds,
        threshold: _shortHold,
        unit: 's',
      ));
    }
    return issues;
  }

  @override
  List<String> positives(EvaluationContext ctx) {
    final trunk = ctx.seriesOf('trunk')?.summarize();
    return <String>[
      if (trunk != null && trunk.rangeOfMotion <= _still) 'hold_steady',
    ];
  }
}

/// The general pass: what can be said about a movement this build cannot name.
///
/// It measures the same things every other rule set measures (reps, range,
/// tempo) and says only what those numbers support. Every report from it carries
/// the `general_pass` limitation, so nothing here reads as an exercise-specific
/// judgement.
class _GenericEvaluator extends PatternFormEvaluator {
  const _GenericEvaluator();

  static const double _narrow = 30;
  static const double _fast = 0.7;

  @override
  List<FormIssue> evaluate(EvaluationContext ctx) {
    final issues = <FormIssue>[];
    if (ctx.movement.repetitions.isNotEmpty && ctx.movement.range < _narrow) {
      issues.add(_issue(
        code: 'general_short_range',
        severity: IssueSeverity.note,
        confidence: ctx.meanVisibility,
        timestampMs: ctx.movement.repetitions.first.turnMs,
        measured: ctx.movement.range,
        threshold: _narrow,
        unit: 'deg',
      ));
    }
    final tempo = ctx.movement.tempo;
    if (tempo.meanEccentricMs > 0 && tempo.meanEccentricMs < _fast * 1000) {
      issues.add(_issue(
        code: 'tempo_fast_eccentric',
        severity: IssueSeverity.note,
        confidence: 0.9,
        timestampMs: ctx.movement.repetitions.first.startMs,
        measured: tempo.meanEccentricMs / 1000,
        threshold: _fast,
        unit: 's',
      ));
    }
    return issues;
  }

  @override
  List<String> positives(EvaluationContext ctx) {
    final consistency = ctx.movement.tempo.consistency;
    return <String>[
      if (consistency != null && consistency >= 0.8 && ctx.movement.repetitions.length >= 3)
        'tempo_consistent',
    ];
  }

  @override
  List<Limitation> limitations(EvaluationContext ctx) => const <Limitation>[
        Limitation(code: 'general_pass'),
      ];
}
