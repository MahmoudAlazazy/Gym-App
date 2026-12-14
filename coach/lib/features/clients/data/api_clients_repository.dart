import '../../../core/network/api_client.dart';
import '../../sessions/domain/coach_session.dart';
import '../domain/client_answers.dart';
import '../domain/client_detail.dart';
import '../domain/coach_client.dart';
import 'clients_repository.dart';

/// The coach's roster and one client's page, through the API.
///
/// The roster call already carries the plan, the programme, this week's
/// sessions, the last message and the questionnaire answers, so the list costs
/// one request. The client page then adds that client's assignments and meal
/// check-ins.
class ApiClientsRepository implements ClientsRepository {
  ApiClientsRepository(this._api);

  final ApiClient _api;

  double? _num(Object? v) => v is num ? v.toDouble() : (v is String ? double.tryParse(v) : null);
  int? _int(Object? v) => v is num ? v.toInt() : (v is String ? int.tryParse(v) : null);

  DateTime? _date(Object? v) {
    final raw = v as String?;
    if (raw == null || raw.isEmpty) return null;
    return DateTime.tryParse(raw)?.toLocal();
  }

  List<Map<String, dynamic>> _items(Object? data) => data is Map<String, dynamic>
      ? (data['items'] as List<dynamic>? ?? const <dynamic>[]).whereType<Map<String, dynamic>>().toList()
      : const <Map<String, dynamic>>[];

  @override
  Future<List<CoachClient>> loadClients() async {
    final data = await _api.get('/api/v1/coach/clients');
    return [for (final row in _items(data)) _client(row)];
  }

  CoachClient _client(Map<String, dynamic> row) {
    final id = row['id'] as String? ?? '';
    final started = _date(row['program_started_at']);
    final weeks = _int(row['program_weeks']);
    final answersAt = _date(row['answers_at']);
    final hasAnswers = row['goal'] != null ||
        row['weight_kg'] != null ||
        row['height_cm'] != null ||
        row['experience_level'] != null ||
        row['days_per_week'] != null;
    return CoachClient(
      id: id,
      fullName: row['full_name'] as String?,
      avatarUrl: row['avatar_url'] as String?,
      phone: row['phone'] as String?,
      planName: row['plan_name'] as String?,
      programTitle: row['program_title'] as String?,
      programWeek: _weekOf(started, weeks),
      programWeeks: weeks,
      sessionsThisWeek: _int(row['sessions_this_week']) ?? 0,
      lastTrainedOn: _date(row['last_trained_on']),
      joinedOn: _date(row['joined_on']),
      answers: hasAnswers
          ? ClientAnswers(
              goal: row['goal'] as String?,
              experience: row['experience_level'] as String?,
              daysPerWeek: _int(row['days_per_week']),
              environment: row['place'] as String?,
              weightKg: _num(row['weight_kg']),
              heightCm: _num(row['height_cm']),
              age: _int(row['age']),
              injuries: row['injuries'] as String?,
              completed: answersAt != null,
            )
          : null,
      unreadMessages: _int(row['unread_messages']) ?? 0,
      lastMessage: row['last_message'] as String?,
      lastMessageAt: _date(row['last_message_at']),
      nextSessionOn: _date(row['next_session_on']),
      nextSessionTitle: row['next_session_title'] as String?,
    );
  }

  /// Which week of the programme he is in: the first day counts as week 1, and
  /// a programme that has run past its last week reports its last week.
  int? _weekOf(DateTime? started, int? weeks) {
    if (started == null) return null;
    final days = DateTime.now().difference(started).inDays;
    final week = days < 0 ? 1 : (days ~/ 7) + 1;
    if (weeks != null && weeks > 0 && week > weeks) return weeks;
    return week;
  }

  @override
  Future<ClientDetail> loadDetail(String clientId) async {
    final data = await _api.get('/api/v1/coach/clients/$clientId');
    final map = data is Map<String, dynamic> ? data : const <String, dynamic>{};
    final clients = await loadClients();
    final client = clients.firstWhere(
      (c) => c.id == clientId,
      orElse: () => CoachClient(id: clientId, fullName: (map['client'] as Map<String, dynamic>?)?['full_name'] as String?),
    );

    final rows = (map['recent_assignments'] as List<dynamic>? ?? const <dynamic>[])
        .whereType<Map<String, dynamic>>()
        .toList();
    final today = DateTime.now();
    final startOfDay = DateTime(today.year, today.month, today.day);
    final upcoming = <Assignment>[];
    final done = <Assignment>[];
    for (final row in rows) {
      final at = _date(row['scheduled_for']);
      if (at == null) continue;
      final assignment = Assignment(
        id: row['id'] as String? ?? '',
        clientId: clientId,
        clientName: client.name,
        title: row['title'] as String? ?? '',
        scheduledFor: at,
        status: row['status'] as String? ?? 'scheduled',
        programId: row['program_id'] as String?,
        programTitle: row['program_title'] as String?,
        sent: row['sent'] as bool? ?? false,
      );
      if (assignment.done) {
        done.add(assignment);
      } else if (!at.isBefore(startOfDay)) {
        upcoming.add(assignment);
      }
    }
    upcoming.sort((a, b) => a.scheduledFor.compareTo(b.scheduledFor));
    done.sort((a, b) => b.scheduledFor.compareTo(a.scheduledFor));

    return ClientDetail(
      client: client,
      upcoming: upcoming.take(10).toList(),
      recentDone: done.take(6).toList(),
      recentMeals: [
        for (final row in (map['recent_meals'] as List<dynamic>? ?? const <dynamic>[]).whereType<Map<String, dynamic>>())
          MealCheckIn(
            id: row['id'] as String? ?? '',
            mealType: row['meal_slot'] as String? ?? '',
            takenAt: _date(row['eaten_on']) ?? _date(row['created_at']) ?? DateTime.now(),
            note: row['note'] as String?,
            calories: _int(row['energy_kcal']),
            photoUrl: row['photo_url'] as String?,
            libraryMealName: row['library_meal_name'] as String?,
          ),
      ],
    );
  }
}
