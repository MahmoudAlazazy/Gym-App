import '../../../core/utils/json_value.dart';
import '../domain/coach_review.dart';

/// The JSON the coach's review travels as: his call on each finding, the moments
/// he marked, his notes and when he approved it.
///
/// It lives here rather than with the model so nothing under `domain/` knows what
/// a map is.

FindingReview findingReviewFromJson(Map<String, dynamic> json) => FindingReview(
      code: json['code'] as String? ?? '',
      decision: FindingDecision.parse(json['decision'] as String?),
      editedText: json['edited_text'] as String?,
    );

TimestampMark timestampMarkFromJson(Map<String, dynamic> json) => TimestampMark(
      timestampMs: (json['timestamp_ms'] as num?)?.toInt() ?? 0,
      note: json['note'] as String? ?? '',
    );

CoachReview coachReviewFromJson(String formCheckId, Map<String, dynamic> json) {
  final findings = <String, FindingReview>{};
  for (final raw in json['findings'] as List<dynamic>? ?? const <dynamic>[]) {
    if (raw is! Map<String, dynamic>) continue;
    final finding = findingReviewFromJson(raw);
    if (finding.code.isEmpty) continue;
    findings[finding.code] = finding;
  }
  return CoachReview(
    formCheckId: formCheckId,
    findings: findings,
    marks: <TimestampMark>[
      for (final raw in json['marks'] as List<dynamic>? ?? const <dynamic>[])
        if (raw is Map<String, dynamic>) timestampMarkFromJson(raw),
    ],
    notes: json['notes'] as String? ?? '',
    approvedAt: JsonValue.date(json['approved_at']),
  );
}

extension FindingReviewJson on FindingReview {
  Map<String, dynamic> toJson() => <String, dynamic>{
        'code': code,
        'decision': decision.name,
        if (editedText != null) 'edited_text': editedText,
      };
}

extension TimestampMarkJson on TimestampMark {
  Map<String, dynamic> toJson() => <String, dynamic>{
        'timestamp_ms': timestampMs,
        'note': note,
      };
}

extension CoachReviewJson on CoachReview {
  Map<String, dynamic> toJson() => <String, dynamic>{
        'findings': findings.values.map((finding) => finding.toJson()).toList(growable: false),
        'marks': marks.map((mark) => mark.toJson()).toList(growable: false),
        'notes': notes,
        if (approvedAt != null) 'approved_at': approvedAt!.toUtc().toIso8601String(),
      };
}
