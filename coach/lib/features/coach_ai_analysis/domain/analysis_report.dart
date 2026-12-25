import 'dart:math' as math;

import 'pose.dart';
import '../../../core/utils/json_value.dart';

/// Where an analysis is in its life, from the moment the coach starts it to the
/// moment he has approved what goes back to the client.
///
/// Stored as its name, so a report written by one build is readable by the next.
enum AnalysisStatus {
  pending,
  downloading,
  processing,
  completed,
  failed,
  reviewed;

  static AnalysisStatus parse(String? value) {
    for (final status in AnalysisStatus.values) {
      if (status.name == value) return status;
    }
    return AnalysisStatus.pending;
  }

  bool get isRunning => this == pending || this == downloading || this == processing;

  bool get isDone => this == completed || this == reviewed;
}

/// How much a finding matters. Three steps, because a fourth would pretend to a
/// precision these rules do not have.
enum IssueSeverity {
  /// Worth knowing, nothing to fix urgently.
  note,

  /// A real deviation from the pattern the rule expects.
  moderate,

  /// Far enough out that a coach would say something about it first.
  major;

  static IssueSeverity parse(String? value) {
    for (final severity in IssueSeverity.values) {
      if (severity.name == value) return severity;
    }
    return IssueSeverity.note;
  }

  int get weight => switch (this) {
        IssueSeverity.note => 1,
        IssueSeverity.moderate => 2,
        IssueSeverity.major => 3,
      };
}

/// One thing the rules found, at the moment it happened.
///
/// A finding carries no sentence of its own: it carries the code of the rule
/// that produced it and the numbers behind it, so the screen can say it in the
/// reader's language and a coach can check the number against the video. Nothing
/// here is a score, and nothing here is a diagnosis.
class FormIssue {
  const FormIssue({
    required this.code,
    required this.severity,
    required this.confidence,
    required this.timestampMs,
    this.endMs,
    this.measured,
    this.threshold,
    this.unit,
    this.landmarks = const <int>[],
    this.repetition,
  });

  /// The rule's stable id, e.g. `squat_shallow_depth`.
  final String code;
  final IssueSeverity severity;

  /// 0 to 1: how much of the evidence behind this rule was actually seen. A
  /// finding from half a body is reported at low confidence, not dropped.
  final double confidence;

  /// The moment in the clip the finding points at, in milliseconds.
  final int timestampMs;

  /// The end of the stretch the finding covers, when it is not a single moment.
  final int? endMs;

  /// The measurement the rule compared, in [unit].
  final double? measured;
  final double? threshold;
  final String? unit;

  /// The landmark indices the rule read, so a report can say what it looked at.
  final List<int> landmarks;

  /// Which repetition it belongs to, counting from 1, when it belongs to one.
  final int? repetition;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'code': code,
        'severity': severity.name,
        'confidence': _round(confidence),
        'timestamp_ms': timestampMs,
        if (endMs != null) 'end_ms': endMs,
        if (measured != null) 'measured': _round(measured!),
        if (threshold != null) 'threshold': _round(threshold!),
        if (unit != null) 'unit': unit,
        if (landmarks.isNotEmpty) 'landmarks': landmarks,
        if (repetition != null) 'repetition': repetition,
      };

  static FormIssue fromJson(Map<String, dynamic> json) => FormIssue(
        code: json['code'] as String? ?? 'unknown',
        severity: IssueSeverity.parse(json['severity'] as String?),
        confidence: _toDouble(json['confidence']),
        timestampMs: _toInt(json['timestamp_ms']),
        endMs: json['end_ms'] == null ? null : _toInt(json['end_ms']),
        measured: json['measured'] == null ? null : _toDouble(json['measured']),
        threshold: json['threshold'] == null ? null : _toDouble(json['threshold']),
        unit: json['unit'] as String?,
        landmarks: (json['landmarks'] as List<dynamic>? ?? const <dynamic>[])
            .whereType<num>()
            .map((value) => value.toInt())
            .toList(growable: false),
        repetition: json['repetition'] == null ? null : _toInt(json['repetition']),
      );
}

/// A stretch of the movement, named by what the body was doing.
enum PhaseKind {
  /// Before the first repetition: the body getting into position.
  setup,

  /// The half of the rep where the working muscle lengthens.
  eccentric,

  /// The turn at the far end of the rep.
  bottom,

  /// The half where the muscle shortens and the body comes back.
  concentric,

  /// The turn at the near end, standing or locked out.
  top,
}

class MovementPhase {
  const MovementPhase({
    required this.kind,
    required this.startMs,
    required this.endMs,
    required this.repetition,
  });

  final PhaseKind kind;
  final int startMs;
  final int endMs;

  /// Which repetition the phase belongs to, from 1. Setup belongs to 0.
  final int repetition;

  int get durationMs => math.max(0, endMs - startMs);

  Map<String, dynamic> toJson() => <String, dynamic>{
        'kind': kind.name,
        'start_ms': startMs,
        'end_ms': endMs,
        'repetition': repetition,
      };

  static MovementPhase fromJson(Map<String, dynamic> json) => MovementPhase(
        kind: PhaseKind.values.firstWhere(
          (value) => value.name == json['kind'],
          orElse: () => PhaseKind.setup,
        ),
        startMs: _toInt(json['start_ms']),
        endMs: _toInt(json['end_ms']),
        repetition: _toInt(json['repetition']),
      );
}

/// One repetition, with the timestamps that make it checkable.
class DetectedRepetition {
  const DetectedRepetition({
    required this.index,
    required this.startMs,
    required this.turnMs,
    required this.endMs,
    required this.minAngle,
    required this.maxAngle,
  });

  /// From 1.
  final int index;

  /// When the rep started: the near end of the range.
  final int startMs;

  /// When the body reached the far end of the range.
  final int turnMs;

  /// When it came back to the near end.
  final int endMs;

  /// The smallest and largest value of the signal the rep was counted from, in
  /// degrees.
  final double minAngle;
  final double maxAngle;

  int get durationMs => math.max(0, endMs - startMs);
  int get eccentricMs => math.max(0, turnMs - startMs);
  int get concentricMs => math.max(0, endMs - turnMs);

  /// The range the body actually moved through.
  double get rangeOfMotion => (maxAngle - minAngle).abs();

  Map<String, dynamic> toJson() => <String, dynamic>{
        'index': index,
        'start_ms': startMs,
        'turn_ms': turnMs,
        'end_ms': endMs,
        'min_angle': _round(minAngle),
        'max_angle': _round(maxAngle),
      };

  static DetectedRepetition fromJson(Map<String, dynamic> json) => DetectedRepetition(
        index: _toInt(json['index']),
        startMs: _toInt(json['start_ms']),
        turnMs: _toInt(json['turn_ms']),
        endMs: _toInt(json['end_ms']),
        minAngle: _toDouble(json['min_angle']),
        maxAngle: _toDouble(json['max_angle']),
      );
}

/// One joint's range across the whole clip.
class JointAngleMeasurement {
  const JointAngleMeasurement({
    required this.joint,
    required this.label,
    required this.minDegrees,
    required this.maxDegrees,
    required this.meanDegrees,
    required this.atMinMs,
    required this.visibility,
    this.side,
  });

  /// Stable id, e.g. `knee`.
  final String joint;

  /// A joint's name for a reader: `knee`, or `left knee` when the rule watched
  /// one side.
  final String label;

  final double minDegrees;
  final double maxDegrees;
  final double meanDegrees;

  /// When the joint was at its smallest angle: the moment a coach looks at.
  final int atMinMs;

  /// Mean visibility of the three landmarks the angle was built from, 0 to 1.
  final double visibility;

  final String? side;

  double get rangeOfMotion => maxDegrees - minDegrees;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'joint': joint,
        'label': label,
        if (side != null) 'side': side,
        'min_deg': _round(minDegrees),
        'max_deg': _round(maxDegrees),
        'mean_deg': _round(meanDegrees),
        'at_min_ms': atMinMs,
        'visibility': _round(visibility),
      };

  static JointAngleMeasurement fromJson(Map<String, dynamic> json) => JointAngleMeasurement(
        joint: json['joint'] as String? ?? '',
        label: json['label'] as String? ?? '',
        side: json['side'] as String?,
        minDegrees: _toDouble(json['min_deg']),
        maxDegrees: _toDouble(json['max_deg']),
        meanDegrees: _toDouble(json['mean_deg']),
        atMinMs: _toInt(json['at_min_ms']),
        visibility: _toDouble(json['visibility']),
      );
}

/// How the set was paced.
class TempoSummary {
  const TempoSummary({
    required this.meanRepMs,
    required this.meanEccentricMs,
    required this.meanConcentricMs,
    required this.consistency,
  });

  final int meanRepMs;
  final int meanEccentricMs;
  final int meanConcentricMs;

  /// 0 to 1: how alike the repetitions were in length. 1 is metronomic. Null
  /// when there were too few reps to say.
  final double? consistency;

  static const TempoSummary empty = TempoSummary(
    meanRepMs: 0,
    meanEccentricMs: 0,
    meanConcentricMs: 0,
    consistency: null,
  );

  Map<String, dynamic> toJson() => <String, dynamic>{
        'mean_rep_ms': meanRepMs,
        'mean_eccentric_ms': meanEccentricMs,
        'mean_concentric_ms': meanConcentricMs,
        if (consistency != null) 'consistency': _round(consistency!),
      };

  static TempoSummary fromJson(Map<String, dynamic> json) => TempoSummary(
        meanRepMs: _toInt(json['mean_rep_ms']),
        meanEccentricMs: _toInt(json['mean_eccentric_ms']),
        meanConcentricMs: _toInt(json['mean_concentric_ms']),
        consistency:
            json['consistency'] == null ? null : _toDouble(json['consistency']),
      );
}

/// What the analysis could see, and therefore what it will not claim.
///
/// A limitation is the honest half of a report: a check that could not be run is
/// said out loud rather than left out, because a coach reading an empty section
/// cannot tell "nothing wrong" from "nothing looked at".
class Limitation {
  const Limitation({
    required this.code,
    this.detail,
    this.blocksAnalysis = false,
  });

  /// Stable id, e.g. `camera_angle_mismatch`.
  final String code;

  /// A number or a name the sentence needs, when the code alone is not enough.
  final String? detail;

  /// True when the clip could not be analysed at all, rather than partly.
  final bool blocksAnalysis;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'code': code,
        if (detail != null) 'detail': detail,
        'blocks': blocksAnalysis,
      };

  static Limitation fromJson(Map<String, dynamic> json) => Limitation(
        code: json['code'] as String? ?? 'unknown',
        detail: json['detail'] as String?,
        blocksAnalysis: json['blocks'] as bool? ?? false,
      );
}

/// The report, as it is stored and as the coach reads it.
///
/// Everything here is measured or counted. There is no form score, because a
/// score would be a formula this engine cannot defend; the coach makes the
/// judgement and the report gives him the timestamps to make it at.
class AnalysisReport {
  const AnalysisReport({
    required this.formCheckId,
    required this.exerciseId,
    required this.exerciseLabel,
    required this.status,
    required this.modelVersion,
    required this.analysisVersion,
    required this.createdAt,
    required this.clipDuration,
    required this.sampledFrames,
    required this.poseFrames,
    required this.view,
    required this.confidence,
    this.repetitions = const <DetectedRepetition>[],
    this.phases = const <MovementPhase>[],
    this.angles = const <JointAngleMeasurement>[],
    this.issues = const <FormIssue>[],
    this.positives = const <String>[],
    this.improvements = const <String>[],
    this.limitations = const <Limitation>[],
    this.tempo = TempoSummary.empty,
    this.failureReason,
  });

  final String formCheckId;

  /// The exercise the rules ran for, e.g. `squat`.
  final String exerciseId;

  /// The exercise as it is shown, in the coach's language at the time of the
  /// run: kept with the report so an old report reads as it did.
  final String exerciseLabel;

  final AnalysisStatus status;
  final String modelVersion;
  final int analysisVersion;
  final DateTime createdAt;

  final Duration clipDuration;
  final int sampledFrames;
  final int poseFrames;

  final CameraViewEstimate view;

  /// 0 to 1. The one number this report will give: how much of what it says is
  /// backed by landmarks it could actually see.
  final double confidence;

  final List<DetectedRepetition> repetitions;
  final List<MovementPhase> phases;
  final List<JointAngleMeasurement> angles;
  final List<FormIssue> issues;

  /// Codes for the things that went right, so the coach's message can open with
  /// something true.
  final List<String> positives;

  /// Codes for the things worth working on, without a measured deviation.
  final List<String> improvements;

  final List<Limitation> limitations;
  final TempoSummary tempo;

  /// Why the run failed, when it did. Never a stack trace.
  final String? failureReason;

  bool get hasPose => poseFrames > 0;

  bool get isUsable => status.isDone && hasPose;

  int get repetitionCount => repetitions.length;

  double get frameCoverage =>
      sampledFrames == 0 ? 0 : poseFrames / sampledFrames;

  /// The issues, worst first, then earliest.
  List<FormIssue> get orderedIssues {
    final sorted = [...issues];
    sorted.sort((a, b) {
      final bySeverity = b.severity.weight.compareTo(a.severity.weight);
      if (bySeverity != 0) return bySeverity;
      return a.timestampMs.compareTo(b.timestampMs);
    });
    return sorted;
  }

  JointAngleMeasurement? angle(String joint) {
    for (final measurement in angles) {
      if (measurement.joint == joint) return measurement;
    }
    return null;
  }

  AnalysisReport copyWith({
    AnalysisStatus? status,
    List<FormIssue>? issues,
    List<String>? improvements,
    DateTime? createdAt,
    String? failureReason,
  }) =>
      AnalysisReport(
        formCheckId: formCheckId,
        exerciseId: exerciseId,
        exerciseLabel: exerciseLabel,
        status: status ?? this.status,
        modelVersion: modelVersion,
        analysisVersion: analysisVersion,
        createdAt: createdAt ?? this.createdAt,
        clipDuration: clipDuration,
        sampledFrames: sampledFrames,
        poseFrames: poseFrames,
        view: view,
        confidence: confidence,
        repetitions: repetitions,
        phases: phases,
        angles: angles,
        issues: issues ?? this.issues,
        positives: positives,
        improvements: improvements ?? this.improvements,
        limitations: limitations,
        tempo: tempo,
        failureReason: failureReason ?? this.failureReason,
      );

  Map<String, dynamic> toJson() => <String, dynamic>{
        'form_check_id': formCheckId,
        'exercise_id': exerciseId,
        'exercise_label': exerciseLabel,
        'status': status.name,
        'model_version': modelVersion,
        'analysis_version': analysisVersion,
        'created_at': createdAt.toUtc().toIso8601String(),
        'clip_duration_ms': clipDuration.inMilliseconds,
        'sampled_frames': sampledFrames,
        'pose_frames': poseFrames,
        'view': {
          'view': view.label,
          'confidence': _round(view.confidence),
          'shoulder_spread': _round(view.shoulderSpread),
          'hip_spread': _round(view.hipSpread),
        },
        'confidence': _round(confidence),
        'repetitions': repetitions.map((r) => r.toJson()).toList(growable: false),
        'phases': phases.map((p) => p.toJson()).toList(growable: false),
        'angles': angles.map((a) => a.toJson()).toList(growable: false),
        'issues': issues.map((i) => i.toJson()).toList(growable: false),
        'positives': positives,
        'improvements': improvements,
        'limitations': limitations.map((l) => l.toJson()).toList(growable: false),
        'tempo': tempo.toJson(),
        if (failureReason != null) 'failure_reason': failureReason,
      };

  static AnalysisReport fromJson(String formCheckId, Map<String, dynamic> json) {
    final view = json['view'] as Map<String, dynamic>? ?? const <String, dynamic>{};
    return AnalysisReport(
      formCheckId: formCheckId,
      exerciseId: json['exercise_id'] as String? ?? '',
      exerciseLabel: json['exercise_label'] as String? ?? '',
      status: AnalysisStatus.parse(json['status'] as String?),
      modelVersion: json['model_version'] as String? ?? '',
      analysisVersion: _toInt(json['analysis_version']),
      createdAt: JsonValue.date(json['created_at']) ??
          DateTime.now(),
      clipDuration: Duration(milliseconds: _toInt(json['clip_duration_ms'])),
      sampledFrames: _toInt(json['sampled_frames']),
      poseFrames: _toInt(json['pose_frames']),
      view: CameraViewEstimate(
        view: CameraView.values.firstWhere(
          (value) => value.name == view['view'],
          orElse: () => CameraView.oblique,
        ),
        confidence: _toDouble(view['confidence']),
        shoulderSpread: _toDouble(view['shoulder_spread']),
        hipSpread: _toDouble(view['hip_spread']),
      ),
      confidence: _toDouble(json['confidence']),
      repetitions: _list(json['repetitions'], DetectedRepetition.fromJson),
      phases: _list(json['phases'], MovementPhase.fromJson),
      angles: _list(json['angles'], JointAngleMeasurement.fromJson),
      issues: _list(json['issues'], FormIssue.fromJson),
      positives: (json['positives'] as List<dynamic>? ?? const <dynamic>[])
          .whereType<String>()
          .toList(growable: false),
      improvements: (json['improvements'] as List<dynamic>? ?? const <dynamic>[])
          .whereType<String>()
          .toList(growable: false),
      limitations: _list(json['limitations'], Limitation.fromJson),
      tempo: json['tempo'] == null
          ? TempoSummary.empty
          : TempoSummary.fromJson(json['tempo'] as Map<String, dynamic>),
      failureReason: json['failure_reason'] as String?,
    );
  }

  /// The version of the rules that wrote this report. Bumped when a threshold
  /// changes, so an old report is not read as if it came from the new rules.
  static const int currentAnalysisVersion = 1;

  /// The pose model this app bundles.
  static const String poseModelVersion = 'mediapipe-pose-landmarker-lite-1';

  static List<T> _list<T>(Object? raw, T Function(Map<String, dynamic>) read) {
    if (raw is! List) return <T>[];
    return [
      for (final item in raw)
        if (item is Map<String, dynamic>) read(item),
    ];
  }
}

double _toDouble(Object? value) {
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value) ?? 0;
  return 0;
}

int _toInt(Object? value) {
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value) ?? 0;
  return 0;
}

double _round(double value) => (value * 10).roundToDouble() / 10;
