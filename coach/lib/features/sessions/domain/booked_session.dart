/// One appointment on the coach's calendar: a client, a time, and the workout
/// the client will train that day.
///
/// This is an `api.sessions` row, not a workout template: a template is what a
/// session contains, an appointment is when it happens with whom.
class BookedSession {
  const BookedSession({
    required this.id,
    required this.clientId,
    this.clientName,
    this.title,
    this.workoutId,
    this.location,
    this.notes,
    this.status = 'scheduled',
    required this.startsAt,
    required this.endsAt,
  });

  final String id;
  final String clientId;
  final String? clientName;

  /// What the appointment is called. The server fills it from the workout's
  /// title when the coach does not write one.
  final String? title;

  /// The template the client will train, when the coach picked one.
  final String? workoutId;

  final String? location;
  final String? notes;

  /// 'scheduled', 'completed', 'canceled' or 'no_show'.
  final String status;

  final DateTime startsAt;
  final DateTime endsAt;

  int get minutes => endsAt.difference(startsAt).inMinutes;

  static DateTime _time(Object? value) =>
      DateTime.parse('$value').toLocal();

  factory BookedSession.fromJson(Map<String, dynamic> row) {
    return BookedSession(
      id: row['id'] as String,
      clientId: row['client_id'] as String,
      clientName: row['client_name'] as String?,
      title: row['title'] as String?,
      workoutId: row['workout_id'] as String?,
      location: row['location'] as String?,
      notes: row['notes'] as String?,
      status: row['status'] as String? ?? 'scheduled',
      startsAt: _time(row['starts_at']),
      endsAt: _time(row['ends_at']),
    );
  }
}
