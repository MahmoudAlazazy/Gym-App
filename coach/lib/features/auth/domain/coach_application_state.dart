import '../../../core/utils/json_value.dart';

/// Where the coach's application stands, as the database records it.
///
/// This is read from `public.coach_applications`, the table migration 16
/// creates. The coach app never writes it: `approve_coach_application()` is the
/// only thing that can set `approved`, and it is not callable from an app role.
/// The app's job is to show the real value, so a coach who is not approved sees
/// why instead of an empty dashboard.
enum CoachApplicationStatus { draft, pending, approved, rejected }

class CoachApplicationState {
  const CoachApplicationState({
    required this.status,
    this.submittedAt,
    this.reviewedAt,
    this.reviewNote,
  });

  final CoachApplicationStatus status;
  final DateTime? submittedAt;
  final DateTime? reviewedAt;
  final String? reviewNote;

  /// The wire value, exactly as the `status` column stores it. An unknown value
  /// is treated as pending: the app must never open for something it does not
  /// recognise.
  static CoachApplicationStatus statusFromWire(Object? value) {
    return switch (value) {
      'draft' => CoachApplicationStatus.draft,
      'approved' => CoachApplicationStatus.approved,
      'rejected' => CoachApplicationStatus.rejected,
      _ => CoachApplicationStatus.pending,
    };
  }

  static CoachApplicationState fromRow(Map<String, dynamic> row) {
    DateTime? parse(Object? value) =>
        JsonValue.day(value);
    return CoachApplicationState(
      status: statusFromWire(row['status']),
      submittedAt: parse(row['submitted_at']),
      reviewedAt: parse(row['reviewed_at']),
      reviewNote: row['review_note'] as String?,
    );
  }
}
