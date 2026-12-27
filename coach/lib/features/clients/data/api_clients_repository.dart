import 'package:fit_club_coach/core/utils/app_clock.dart';

import '../../../core/network/api_client.dart';
import '../../sessions/domain/coach_session.dart';
import '../domain/client_answers.dart';
import '../domain/client_detail.dart';
import '../domain/coach_client.dart';
import '../domain/nutrition_targets.dart';
import 'clients_repository.dart';
import '../../../core/utils/json_value.dart';
import '../../../core/data/read_cache.dart';

/// The coach's roster and one client's page, through the API.
///
/// The roster call already carries the plan, the programme, this week's
/// sessions, the last message and the questionnaire answers, so the list costs
/// one request. The client page then adds that client's assignments and meal
/// check-ins.
class ApiClientsRepository implements ClientsRepository, PagedClientsRepository {
  ApiClientsRepository(this._api, {ReadCache? cache}) : _cache = cache ?? ReadCache();

  final ApiClient _api;

  /// The roster a moment ago is still the roster: coming back to the list from a
  /// client's page reads this instead of the network. A write that changes it
  /// invalidates it.
  final ReadCache _cache;

  double? _num(Object? v) => JsonValue.number(v);
  int? _int(Object? v) => JsonValue.integer(v);

  /// A field that reads as one line but is stored as a list.
  ///
  /// The questionnaire keeps injuries as an array, and the client page shows
  /// them as one sentence. An empty array is "nothing reported", not an empty
  /// line, so it comes back as null. Reading the array as a string threw and
  /// took the whole roster down with it.
  String? _line(Object? v) => JsonValue.line(v);

  DateTime? _date(Object? v) => JsonValue.date(v);

  List<Map<String, dynamic>> _items(Object? data) => JsonValue.items(data);

  @override
  Future<List<CoachClient>> loadClients() => _cache.read('clients', () async {
        final data = await _api.get('/api/v1/coach/clients');
        return [for (final row in _items(data)) _client(row)];
      });

  /// The roster a page at a time. The first page is the one the cache holds, so
  /// opening the list twice in a minute is still one request; later pages are
  /// asked for as they are scrolled to.
  @override
  Future<ClientsPage> loadClientsPage({int page = 1, int limit = 50}) async {
    Future<ClientsPage> ask() async {
      final data = await _api.get('/api/v1/coach/clients', query: {
        'page': page,
        'limit': limit,
      });
      final rows = _items(data);
      return ClientsPage(
        items: [for (final row in rows) _client(row)],
        hasMore: data is Map<String, dynamic> && data['has_more'] == true,
      );
    }

    if (page > 1) return ask();
    return _cache.read('clients', ask);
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
      planNameAr: row['plan_name_ar'] as String?,
      programTitle: row['program_title'] as String?,
      programTitleAr: row['program_title_ar'] as String?,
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
              injuries: _line(row['injuries']),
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
    final days = AppClock.now().difference(started).inDays;
    final week = days < 0 ? 1 : (days ~/ 7) + 1;
    if (weeks != null && weeks > 0 && week > weeks) return weeks;
    return week;
  }

  @override
  Future<ClientDetail> loadDetail(String clientId) => _cache.read('client:$clientId', () => _loadDetail(clientId));

  Future<ClientDetail> _loadDetail(String clientId) async {
    final data = await _api.get('/api/v1/coach/clients/$clientId');
    final map = data is Map<String, dynamic> ? data : const <String, dynamic>{};
    // The page's own call already carries this client in the same shape the
    // roster lists him: no second request, and no roster to search through.
    final row = map['roster'];
    final client = row is Map<String, dynamic>
        ? _client(row)
        : CoachClient(
            id: clientId,
            fullName: (map['client'] as Map<String, dynamic>?)?['full_name'] as String?,
          );

    final rows = (map['recent_assignments'] as List<dynamic>? ?? const <dynamic>[])
        .whereType<Map<String, dynamic>>()
        .toList();
    final today = AppClock.now();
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
        programTitleAr: row['program_title_ar'] as String?,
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
      targets: ClientTargets.from([
        for (final row in (map['nutrition_targets'] as List<dynamic>? ?? const <dynamic>[])
            .whereType<Map<String, dynamic>>())
          _target(row),
      ]),
      upcoming: upcoming.take(10).toList(),
      recentDone: done.take(6).toList(),
      recentMeals: [
        for (final row in (map['recent_meals'] as List<dynamic>? ?? const <dynamic>[]).whereType<Map<String, dynamic>>())
          MealCheckIn(
            id: row['id'] as String? ?? '',
            mealType: row['meal_slot'] as String? ?? '',
            takenAt: _date(row['eaten_on']) ?? _date(row['created_at']) ?? AppClock.now(),
            note: row['note'] as String?,
            calories: _int(row['energy_kcal']),
            photoUrl: row['photo_url'] as String?,
            libraryMealName: row['library_meal_name'] as String?,
          ),
      ],
    );
  }

  /// The numbers a suggestion was worked out from. The API stores them next to
  /// the suggestion, and a target the coach set carries none.
  TargetInputs? _inputs(Object? raw) {
    if (raw is! Map) return null;
    final map = raw.cast<String, dynamic>();
    final inputs = TargetInputs(
      weightKg: _num(map['weight_kg']),
      goal: map['goal'] as String?,
      daysPerWeek: _int(map['days_per_week']),
      heightCm: _num(map['height_cm']),
      age: _int(map['age']),
      usedFallbackWeight: map['used_fallback_weight'] as bool? ?? false,
    );
    return inputs.isEmpty && !inputs.usedFallbackWeight ? null : inputs;
  }

  CoachNutritionTarget _target(Map<String, dynamic> row) => CoachNutritionTarget(
        id: row['id'] as String? ?? '',
        energyKcal: (_num(row['energy_kcal']) ?? 0).round(),
        proteinG: (_num(row['protein_g']) ?? 0).round(),
        carbG: (_num(row['carb_g']) ?? 0).round(),
        fatG: (_num(row['fat_g']) ?? 0).round(),
        fibreG: _num(row['fibre_g'])?.round(),
        source: row['source'] as String? ?? 'suggested',
        approvedAt: _date(row['approved_at']),
        effectiveFrom: _date(row['effective_from']),
        createdAt: _date(row['created_at']),
        inputs: _inputs(row['inputs']),
      );

  @override
  Future<void> removeMealPhoto(String clientId, String mealId) async {
    _cache.invalidate('client:$clientId');
    await _api.patch(
      '/api/v1/coach/clients/$clientId/meals/$mealId',
      body: {'photo_url': null},
    );
  }

  @override
  Future<void> approveTargets(String clientId, TargetNumbers numbers) async {
    _cache.invalidate('client:$clientId');
    await _api.put('/api/v1/coach/clients/$clientId/targets', body: {
      'energy_kcal': numbers.energyKcal,
      'protein_g': numbers.proteinG,
      'carb_g': numbers.carbG,
      'fat_g': numbers.fatG,
      if (numbers.fibreG != null) 'fibre_g': numbers.fibreG,
    });
  }
}
