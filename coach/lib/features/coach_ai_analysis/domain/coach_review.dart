import 'analysis_report.dart';
import '../../../core/utils/json_value.dart';

/// What the coach did with one finding.
enum FindingDecision {
  /// Not looked at yet. A pending finding is not sent to the client.
  pending,
  accepted,
  rejected;

  static FindingDecision parse(String? value) {
    for (final decision in FindingDecision.values) {
      if (decision.name == value) return decision;
    }
    return FindingDecision.pending;
  }
}

/// The coach's call on one finding, and the words he would use instead.
class FindingReview {
  const FindingReview({
    required this.code,
    this.decision = FindingDecision.pending,
    this.editedText,
  });

  final String code;
  final FindingDecision decision;

  /// His own sentence for this finding, when he rewrote it. The analysis's
  /// wording is never sent over the top of his.
  final String? editedText;

  FindingReview copyWith({FindingDecision? decision, String? editedText, bool clearText = false}) =>
      FindingReview(
        code: code,
        decision: decision ?? this.decision,
        editedText: clearText ? null : (editedText ?? this.editedText),
      );

  Map<String, dynamic> toJson() => <String, dynamic>{
        'code': code,
        'decision': decision.name,
        if (editedText != null) 'edited_text': editedText,
      };

  static FindingReview fromJson(Map<String, dynamic> json) => FindingReview(
        code: json['code'] as String? ?? '',
        decision: FindingDecision.parse(json['decision'] as String?),
        editedText: json['edited_text'] as String?,
      );
}

/// A moment the coach marked himself, with what he wants to say about it.
class TimestampMark {
  const TimestampMark({required this.timestampMs, required this.note});

  final int timestampMs;
  final String note;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'timestamp_ms': timestampMs,
        'note': note,
      };

  static TimestampMark fromJson(Map<String, dynamic> json) => TimestampMark(
        timestampMs: (json['timestamp_ms'] as num?)?.toInt() ?? 0,
        note: json['note'] as String? ?? '',
      );
}

/// The coach's review of a report: what he kept, what he dropped, what he
/// rewrote, and the moments he marked himself.
///
/// The report is the machine's opinion and this is the coach's. They are stored
/// apart on purpose, because the client must only ever receive the second one.
class CoachReview {
  const CoachReview({
    required this.formCheckId,
    this.findings = const <String, FindingReview>{},
    this.marks = const <TimestampMark>[],
    this.notes = '',
    this.approvedAt,
  });

  final String formCheckId;
  final Map<String, FindingReview> findings;
  final List<TimestampMark> marks;

  /// Free notes from the coach, sent as their own paragraph.
  final String notes;

  /// Set when he sent it. Null means it has not gone to the client.
  final DateTime? approvedAt;

  bool get hasApproved => approvedAt != null;

  FindingDecision decisionFor(String code) =>
      findings[code]?.decision ?? FindingDecision.pending;

  CoachReview decide(String code, FindingDecision decision) {
    final next = Map<String, FindingReview>.from(findings);
    final current = next[code] ?? FindingReview(code: code);
    next[code] = current.copyWith(decision: decision);
    return _copy(findings: next);
  }

  CoachReview edit(String code, String? text) {
    final next = Map<String, FindingReview>.from(findings);
    final current = next[code] ?? FindingReview(code: code);
    final trimmed = text?.trim();
    next[code] = (trimmed == null || trimmed.isEmpty)
        ? current.copyWith(clearText: true)
        : current.copyWith(editedText: trimmed);
    return _copy(findings: next);
  }

  CoachReview addMark(TimestampMark mark) =>
      _copy(marks: <TimestampMark>[...marks, mark]..sort((a, b) => a.timestampMs.compareTo(b.timestampMs)));

  CoachReview removeMarkAt(int timestampMs) =>
      _copy(marks: marks.where((mark) => mark.timestampMs != timestampMs).toList(growable: false));

  CoachReview withNotes(String value) => _copy(notes: value);

  CoachReview approved(DateTime at) => _copy(approvedAt: at);

  CoachReview _copy({
    Map<String, FindingReview>? findings,
    List<TimestampMark>? marks,
    String? notes,
    DateTime? approvedAt,
  }) =>
      CoachReview(
        formCheckId: formCheckId,
        findings: findings ?? this.findings,
        marks: marks ?? this.marks,
        notes: notes ?? this.notes,
        approvedAt: approvedAt ?? this.approvedAt,
      );

  /// The message that will reach the client, built only from what the coach
  /// kept.
  ///
  /// [line] turns a finding into the sentence for it; the coach's own rewrite
  /// wins when there is one. Returns null when nothing was kept, because an
  /// empty message is not feedback.
  String? approvedFeedback(
    List<FormIssue> issues, {
    required String Function(FormIssue issue) line,
    required String Function(int timestampMs) stamp,
  }) {
    final kept = issues.where((issue) => decisionFor(issue.code) == FindingDecision.accepted);
    final paragraphs = <String>[];
    for (final issue in kept) {
      final own = findings[issue.code]?.editedText;
      final body = (own == null || own.trim().isEmpty) ? line(issue) : own.trim();
      paragraphs.add('${stamp(issue.timestampMs)}\n$body');
    }
    for (final mark in marks) {
      if (mark.note.trim().isEmpty) continue;
      paragraphs.add('${stamp(mark.timestampMs)}\n${mark.note.trim()}');
    }
    final notes = this.notes.trim();
    if (notes.isNotEmpty) paragraphs.add(notes);
    if (paragraphs.isEmpty) return null;
    return paragraphs.join('\n\n');
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'findings': findings.values.map((finding) => finding.toJson()).toList(growable: false),
        'marks': marks.map((mark) => mark.toJson()).toList(growable: false),
        'notes': notes,
        if (approvedAt != null) 'approved_at': approvedAt!.toUtc().toIso8601String(),
      };

  static CoachReview fromJson(String formCheckId, Map<String, dynamic> json) {
    final findings = <String, FindingReview>{};
    for (final raw in json['findings'] as List<dynamic>? ?? const <dynamic>[]) {
      if (raw is! Map<String, dynamic>) continue;
      final finding = FindingReview.fromJson(raw);
      if (finding.code.isEmpty) continue;
      findings[finding.code] = finding;
    }
    return CoachReview(
      formCheckId: formCheckId,
      findings: findings,
      marks: <TimestampMark>[
        for (final raw in json['marks'] as List<dynamic>? ?? const <dynamic>[])
          if (raw is Map<String, dynamic>) TimestampMark.fromJson(raw),
      ],
      notes: json['notes'] as String? ?? '',
      approvedAt: JsonValue.date(json['approved_at']),
    );
  }
}
