import '../domain/analysis_report.dart';
import '../domain/pose.dart';

/// The JSON the analysis report travels as.
///
/// It lives here rather than with the model so nothing under `domain/` knows what
/// a map is: the engines and the cubit read the report, and only the repository
/// and the tests that fake it write one out or read one back.

FormIssue formIssueFromJson(Map<String, dynamic> json) => FormIssue(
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

MovementPhase movementPhaseFromJson(Map<String, dynamic> json) => MovementPhase(
      kind: PhaseKind.values.firstWhere(
        (value) => value.name == json['kind'],
        orElse: () => PhaseKind.setup,
      ),
      startMs: _toInt(json['start_ms']),
      endMs: _toInt(json['end_ms']),
      repetition: _toInt(json['repetition']),
    );

DetectedRepetition detectedRepetitionFromJson(Map<String, dynamic> json) => DetectedRepetition(
      index: _toInt(json['index']),
      startMs: _toInt(json['start_ms']),
      turnMs: _toInt(json['turn_ms']),
      endMs: _toInt(json['end_ms']),
      minAngle: _toDouble(json['min_angle']),
      maxAngle: _toDouble(json['max_angle']),
    );

JointAngleMeasurement jointAngleMeasurementFromJson(Map<String, dynamic> json) => JointAngleMeasurement(
      joint: json['joint'] as String? ?? '',
      label: json['label'] as String? ?? '',
      side: json['side'] as String?,
      minDegrees: _toDouble(json['min_deg']),
      maxDegrees: _toDouble(json['max_deg']),
      meanDegrees: _toDouble(json['mean_deg']),
      atMinMs: _toInt(json['at_min_ms']),
      visibility: _toDouble(json['visibility']),
    );

TempoSummary tempoSummaryFromJson(Map<String, dynamic> json) => TempoSummary(
      meanRepMs: _toInt(json['mean_rep_ms']),
      meanEccentricMs: _toInt(json['mean_eccentric_ms']),
      meanConcentricMs: _toInt(json['mean_concentric_ms']),
      consistency:
          json['consistency'] == null ? null : _toDouble(json['consistency']),
    );

Limitation limitationFromJson(Map<String, dynamic> json) => Limitation(
      code: json['code'] as String? ?? 'unknown',
      detail: json['detail'] as String?,
      blocksAnalysis: json['blocks'] as bool? ?? false,
    );

AnalysisReport analysisReportFromJson(String formCheckId, Map<String, dynamic> json) {
  final view = json['view'] as Map<String, dynamic>? ?? const <String, dynamic>{};
  return AnalysisReport(
    formCheckId: formCheckId,
    exerciseId: json['exercise_id'] as String? ?? '',
    pattern: json['pattern'] as String? ?? 'generic',
    exerciseLabel: json['exercise_label'] as String? ?? '',
    status: AnalysisStatus.parse(json['status'] as String?),
    modelVersion: json['model_version'] as String? ?? '',
    analysisVersion: _toInt(json['analysis_version']),
    createdAt: _toDate(json['created_at']) ?? DateTime.now(),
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
    repetitions: _list(json['repetitions'], detectedRepetitionFromJson),
    phases: _list(json['phases'], movementPhaseFromJson),
    angles: _list(json['angles'], jointAngleMeasurementFromJson),
    issues: _list(json['issues'], formIssueFromJson),
    positives: (json['positives'] as List<dynamic>? ?? const <dynamic>[])
        .whereType<String>()
        .toList(growable: false),
    improvements: (json['improvements'] as List<dynamic>? ?? const <dynamic>[])
        .whereType<String>()
        .toList(growable: false),
    limitations: _list(json['limitations'], limitationFromJson),
    tempo: json['tempo'] == null
        ? TempoSummary.empty
        : tempoSummaryFromJson(json['tempo'] as Map<String, dynamic>),
    failureReason: json['failure_reason'] as String?,
  );
}

extension FormIssueJson on FormIssue {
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
}

extension MovementPhaseJson on MovementPhase {
  Map<String, dynamic> toJson() => <String, dynamic>{
        'kind': kind.name,
        'start_ms': startMs,
        'end_ms': endMs,
        'repetition': repetition,
      };
}

extension DetectedRepetitionJson on DetectedRepetition {
  Map<String, dynamic> toJson() => <String, dynamic>{
        'index': index,
        'start_ms': startMs,
        'turn_ms': turnMs,
        'end_ms': endMs,
        'min_angle': _round(minAngle),
        'max_angle': _round(maxAngle),
      };
}

extension JointAngleMeasurementJson on JointAngleMeasurement {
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
}

extension TempoSummaryJson on TempoSummary {
  Map<String, dynamic> toJson() => <String, dynamic>{
        'mean_rep_ms': meanRepMs,
        'mean_eccentric_ms': meanEccentricMs,
        'mean_concentric_ms': meanConcentricMs,
        if (consistency != null) 'consistency': _round(consistency!),
      };
}

extension LimitationJson on Limitation {
  Map<String, dynamic> toJson() => <String, dynamic>{
        'code': code,
        if (detail != null) 'detail': detail,
        'blocks': blocksAnalysis,
      };
}

extension AnalysisReportJson on AnalysisReport {
  Map<String, dynamic> toJson() => <String, dynamic>{
        'form_check_id': formCheckId,
        'exercise_id': exerciseId,
        'pattern': pattern,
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

DateTime? _toDate(Object? value) {
  if (value is! String) return null;
  final raw = value.trim();
  if (raw.isEmpty) return null;
  return DateTime.tryParse(raw)?.toLocal();
}

List<T> _list<T>(Object? raw, T Function(Map<String, dynamic>) read) {
  if (raw is! List) return <T>[];
  return [
    for (final item in raw)
      if (item is Map<String, dynamic>) read(item),
  ];
}
