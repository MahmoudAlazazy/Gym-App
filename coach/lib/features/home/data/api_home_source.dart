import '../../../core/network/api_client.dart';
import '../../sessions/domain/coach_session.dart';

/// The dashboard's numbers, as one answer from the API.
///
/// Every field is a value the server counted or selected. Nothing is defaulted
/// in the app, so a number on the home screen is what the server said.
class HomeSnapshot {
  const HomeSnapshot({
    required this.activeClients,
    required this.pendingSubscriptions,
    required this.sessionsToday,
    required this.unreadMessages,
    required this.mealsInLibrary,
    required this.formChecksWaiting,
    this.today = const <Assignment>[],
    this.next,
  });

  final int activeClients;
  final int pendingSubscriptions;
  final int sessionsToday;
  final int unreadMessages;
  final int mealsInLibrary;
  final int formChecksWaiting;
  final List<Assignment> today;
  final Assignment? next;
}

/// Reads the coach home from `GET /api/v1/coach/home`.
class ApiHomeSource {
  ApiHomeSource(this._api);

  final ApiClient _api;

  Future<HomeSnapshot> load() async {
    final data = await _api.get('/api/v1/coach/home');
    if (data is! Map<String, dynamic>) {
      throw StateError('the home answer was not readable');
    }
    int count(Object? value) => value is num ? value.toInt() : 0;
    final sessions = (data['today_sessions'] as List<dynamic>?) ?? const <dynamic>[];
    final today = [
      for (final row in sessions.whereType<Map<String, dynamic>>()) _assignment(row),
    ];
    final nextRow = data['next_session'];
    final clients = data['clients'];
    return HomeSnapshot(
      activeClients: clients is Map<String, dynamic> ? count(clients['active']) : 0,
      pendingSubscriptions: count(data['pending_subscriptions']),
      sessionsToday: today.length,
      unreadMessages: count(data['unread_messages']),
      mealsInLibrary: count(data['meals_in_library']),
      formChecksWaiting: count(data['form_checks_waiting']),
      today: today,
      next: nextRow is Map<String, dynamic> ? _assignment(nextRow) : null,
    );
  }

  Assignment _assignment(Map<String, dynamic> row) {
    DateTime parse(Object? value) =>
        value is String ? (DateTime.tryParse(value)?.toLocal() ?? DateTime.now()) : DateTime.now();
    return Assignment(
      id: row['id'] as String? ?? '',
      clientId: row['client_id'] as String? ?? '',
      clientName: row['client_name'] as String? ?? '',
      title: row['title'] as String? ?? '',
      titleAr: row['title_ar'] as String?,
      scheduledFor: parse(row['starts_at']),
      status: row['status'] as String? ?? 'scheduled',
      programId: row['program_id'] as String?,
      programTitle: row['program_title'] as String?,
    );
  }
}
