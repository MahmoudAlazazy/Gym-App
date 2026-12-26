import 'package:fit_club_coach/core/utils/app_clock.dart';

import '../../../core/network/api_client.dart';
import '../domain/coach_session.dart';
import 'assignments_repository.dart';
import '../../../core/utils/json_value.dart';

/// Putting a session on a client's calendar, through the API.
///
/// The API stores the day a session is planned for, not the moment it was
/// handed over, so [Assignment.sent] means "the client can see it": the day has
/// arrived or the session has moved past `scheduled`. That is the same rule the
/// client page uses, so the two screens cannot disagree.
class ApiAssignmentsRepository implements AssignmentsRepository {
  ApiAssignmentsRepository(this._api);

  final ApiClient _api;

  List<Map<String, dynamic>> _items(Object? data) => data is Map<String, dynamic>
      ? (data['items'] as List<dynamic>? ?? const <dynamic>[]).whereType<Map<String, dynamic>>().toList()
      : const <Map<String, dynamic>>[];

  /// The day the API stored, read as a plain date so a device in any timezone
  /// sees the day the coach picked.
  DateTime _day(Object? raw) {
    final text = raw as String? ?? '';
    if (text.length >= 10) {
      final date = JsonValue.day(text);
      if (date != null) return DateTime(date.year, date.month, date.day);
    }
    return AppClock.now();
  }

  Assignment _assignment(Map<String, dynamic> row) {
    final scheduledFor = _day(row['scheduled_for']);
    final status = row['status'] as String? ?? 'scheduled';
    final today = AppClock.now();
    final startOfToday = DateTime(today.year, today.month, today.day);
    return Assignment(
      id: row['id'] as String? ?? '',
      clientId: row['client_id'] as String? ?? '',
      clientName: row['client_name'] as String? ?? '',
      title: row['title'] as String? ?? '',
      scheduledFor: scheduledFor,
      status: status,
      programId: row['program_id'] as String?,
      programTitle: row['program_title'] as String?,
      sent: status != 'scheduled' || !scheduledFor.isAfter(startOfToday),
    );
  }

  @override
  Future<List<Assignment>> loadForDay(DateTime day) async {
    final data = await _api.get('/api/v1/coach/assignments', query: {
      'from': _date(day),
      'to': _date(day),
      'sort': 'asc',
      'limit': 100,
    });
    return [for (final row in _items(data)) _assignment(row)];
  }

  @override
  Future<List<Assignment>> loadUpcoming({int limit = 20}) async {
    final data = await _api.get('/api/v1/coach/assignments', query: {
      'from': _date(AppClock.now()),
      'sort': 'asc',
      'limit': limit,
    });
    return [for (final row in _items(data)) _assignment(row)];
  }

  @override
  Future<void> assign({
    required String clientId,
    required String workoutId,
    DateTime? date,
    String? programId,
  }) async {
    await _api.post('/api/v1/coach/assignments', body: {
      'client_id': clientId,
      'workout_id': workoutId,
      'scheduled_for': _date(date ?? AppClock.now()),
      if (programId != null) 'program_id': programId,
    });
  }

  static String _date(DateTime day) =>
      '${day.year.toString().padLeft(4, '0')}-${day.month.toString().padLeft(2, '0')}-'
      '${day.day.toString().padLeft(2, '0')}';
}
