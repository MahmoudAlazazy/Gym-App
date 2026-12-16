import '../../../../core/network/api_cache.dart';
import '../../../../core/network/api_config.dart';
import '../../../../core/network/json_number.dart';
import '../../domain/energy_estimate.dart';
import '../../domain/entities/home_overview.dart';
import 'home_data_source.dart';

/// The home screen over the FIT CLUB API.
///
/// One read instead of six: the API answers with the summary, the client's own
/// display fields, his coach card, the week ring, and the logged sets behind the
/// ring. The active-energy number is still worked out **here**, from those sets
/// and the app's own MET table - the server does not estimate it, so the two can
/// never drift apart.
///
/// The cache lives sixty seconds. Home is a picture of today - sessions, meals,
/// the unread count - and a person can change it himself, so it is the shortest
/// lived read in the app, and every write under /api/v1/client drops it.
class ApiHomeDataSource implements HomeDataSource {
  /// A stored path as a link: the API keeps uploads under its own host.
  String? _url(Object? raw) {
    final path = raw is String ? raw.trim() : '';
    if (path.isEmpty) return null;
    if (path.startsWith('http://') || path.startsWith('https://')) return path;
    final base = ApiConfig.normalizedBaseUrl;
    return path.startsWith('/') ? '$base$path' : '$base/$path';
  }

  ApiHomeDataSource(this._api);

  final CachedApiClient _api;

  static const Duration ttl = Duration(seconds: 60);

  @override
  Future<HomeOverview> load({required DateTime today}) async {
    final data = await _api.get('/api/v1/client/home', ttl: ttl);
    final map = data is Map
        ? data.map((key, value) => MapEntry('$key', value))
        : const <String, dynamic>{};

    final client = _map(map['client']);
    final coachCard = _map(map['coach_card']);
    final week = _map(map['week']);
    final workout = _map(map['today_workout']);

    return HomeOverview(
      firstName: _firstName(client['full_name'] as String?),
      avatarUrl: client['avatar_url'] as String?,
      coach: coachCard.isEmpty
          ? null
          : CoachSummary(
              id: '${coachCard['id']}',
              name: coachCard['name'] as String?,
              headline: coachCard['headline'] as String?,
              avatarUrl: coachCard['avatar_url'] as String?,
            ),
      today: workout.isEmpty
          ? null
          : TodayWorkout(
              assignmentId: '${workout['id']}',
              workoutId: '${workout['workout_id']}',
              title: (workout['title'] as String?) ?? '',
              level: workout['level'] as String?,
              durationMinutes: jsonInt(workout['duration_minutes']),
              exerciseCount: jsonInt(workout['exercise_count']) ?? 0,
              exercises: _exercises(workout['exercises']),
              focus: (workout['focus'] is List)
                  ? (workout['focus'] as List).map((e) => '$e').toList()
                  : const [],
            ),
      weekWorkouts: _weekWorkouts(map['week_workouts']),
      upcomingSessions: _sessions(map['upcoming_sessions']),
      progress: WeeklyProgress(
        completedDays: jsonInt(week['completed_days']) ?? 0,
        targetDays: jsonInt(week['target_days']),
        streakDays: jsonInt(week['streak_days']) ?? 0,
        caloriesKcal: _weekKcal(
          weightKg: jsonDouble(client['weight_kg']),
          sets: map['logged_sets'],
        ),
      ),
    );
  }

  List<WorkoutExercise> _exercises(Object? rows) {
    if (rows is! List) return const [];
    return [
      for (final row in rows)
        if (row is Map)
          WorkoutExercise(
            name: '${row['name'] ?? ''}',
            sets: jsonInt(row['sets']) ?? 0,
            reps: '${row['reps'] ?? ''}',
            targetMuscle: row['target_muscle'] as String?,
            nameAr: (row['name_ar'] as String?)?.trim().isEmpty ?? true
                ? null
                : (row['name_ar'] as String).trim(),
            id: row['id'] as String?,
            mediaUrl: _url(row['media_path']),
            clipUrl: _url(row['media_clip_path']),
          ),
    ];
  }

  List<UpcomingSession> _sessions(Object? rows) {
    if (rows is! List) return const [];
    return [
      for (final row in rows)
        if (row is Map && row['starts_at'] != null)
          UpcomingSession(
            title: '${row['title'] ?? ''}',
            startsAt: DateTime.tryParse('${row['starts_at']}')?.toLocal() ??
                DateTime(1970),
          ),
    ];
  }

  List<WeekWorkout> _weekWorkouts(Object? rows) {
    if (rows is! List) return const [];
    return [
      for (final row in rows)
        if (row is Map && row['scheduled_for'] != null)
          WeekWorkout(
            date:
                DateTime.tryParse('${row['scheduled_for']}') ?? DateTime(1970),
            status: '${row['status'] ?? ''}',
            title: row['title'] as String?,
          ),
    ];
  }

  /// The same estimate the Supabase path made: group the week's sets by the
  /// session they belong to, take the window from the first to the last set, and
  /// let [estimateKcal] do the arithmetic.
  int? _weekKcal({required double? weightKg, required Object? sets}) {
    if (sets is! List || sets.isEmpty) return null;
    final byAssignment = <String, List<Map<String, dynamic>>>{};
    for (final entry in sets) {
      if (entry is! Map) continue;
      final row = entry.map((key, value) => MapEntry('$key', value));
      final assignmentId = '${row['assignment_id']}';
      (byAssignment[assignmentId] ??= <Map<String, dynamic>>[]).add(row);
    }

    var total = 0;
    var any = false;
    for (final rows in byAssignment.values) {
      final stamps = <DateTime>[
        for (final row in rows)
          if (row['completed_at'] != null)
            DateTime.parse('${row['completed_at']}').toLocal(),
      ]..sort();
      if (stamps.isEmpty) continue;
      final window = stamps.last.difference(stamps.first);
      final efforts = <SetEffort>[
        for (final row in rows)
          SetEffort(
            met: metByCategory[(row['category'] as String?) ?? 'strength'] ??
                metByCategory['strength']!,
            rpe: jsonInt(row['rpe']),
          ),
      ];
      final kcal =
          estimateKcal(bodyKg: weightKg, window: window, sets: efforts);
      if (kcal == null) continue;
      total += kcal;
      any = true;
    }
    return any ? total : null;
  }

  String? _firstName(String? fullName) {
    final name = fullName?.trim();
    if (name == null || name.isEmpty) return null;
    return name.split(RegExp(r'\s+')).first;
  }

  Map<String, dynamic> _map(Object? value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) return value.map((key, item) => MapEntry('$key', item));
    return const <String, dynamic>{};
  }
}
