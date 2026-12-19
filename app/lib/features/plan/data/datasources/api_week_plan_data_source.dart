import '../../../../core/network/api_cache.dart';
import '../../../../core/network/api_config.dart';
import '../../../../core/network/json_number.dart';
import '../../domain/entities/week_plan.dart';
import 'week_plan_data_source.dart';

/// The week plan over the FIT CLUB API.
///
/// The server does the shaping the app used to do in Dart: which week of the
/// programme today falls in, the coach's name, and each day's assignment status.
/// Five minutes of cache, because a coach can edit the plan during a session and
/// a client should not be looking at yesterday's version for longer than that;
/// any write under /api/v1/client drops it.
class ApiWeekPlanDataSource implements WeekPlanDataSource {
  ApiWeekPlanDataSource(this._api);

  final CachedApiClient _api;

  static const Duration ttl = Duration(minutes: 5);

  /// The still of the day's first movement, absolute, or null when the
  /// catalogue row has no picture.
  String? _firstStill(Object? exercises) {
    if (exercises is! List) return null;
    for (final entry in exercises) {
      if (entry is! Map) continue;
      final raw = entry['catalogue_media_path'];
      final path = raw is String ? raw.trim() : '';
      if (path.isEmpty) continue;
      if (path.startsWith('http://') || path.startsWith('https://')) return path;
      final base = ApiConfig.normalizedBaseUrl;
      return path.startsWith('/') ? '$base$path' : '$base/$path';
    }
    return null;
  }

  /// The muscles the day's exercises train: each one once, in the order the
  /// session performs them, so the card names what he is about to work.
  static List<String> _musclesOf(Object? exercises) {
    if (exercises is! List) return const [];
    final seen = <String>{};
    final muscles = <String>[];
    for (final entry in exercises) {
      if (entry is! Map) continue;
      final raw = entry['target_muscle'];
      final muscle = raw is String ? raw.trim().toLowerCase() : '';
      if (muscle.isEmpty || !seen.add(muscle)) continue;
      muscles.add(muscle);
    }
    return muscles;
  }

  @override
  Future<WeekPlan?> current({required DateTime today}) async {
    final data = await _api.get('/api/v1/client/program', ttl: ttl);
    final map = data is Map
        ? data.map((key, value) => MapEntry('$key', value))
        : const <String, dynamic>{};
    final program = _map(map['program']);
    // No programme is not "no plan": he may have built his own, and the week
    // still has to open with them.
    final ownDays = map['own_days'];

    final weeks = jsonInt(program['weeks']) ?? 4;
    final weekIndex = jsonInt(map['week_index']) ?? 1;
    final days = map['days'];
    final hasProgram = program.isNotEmpty;
    if (!hasProgram && (ownDays is! List || ownDays.isEmpty)) return null;
    final monday = DateTime(today.year, today.month, today.day)
        .subtract(Duration(days: today.weekday - 1));

    final sessions = <PlanSession>[];
    if (days is List) {
      for (final entry in days) {
        if (entry is! Map) continue;
        final row = entry.map((key, value) => MapEntry('$key', value));
        final dayOfWeek = jsonInt(row['day_of_week']);
        if (dayOfWeek == null) continue;
        sessions.add(PlanSession(
          date: monday.add(Duration(days: dayOfWeek - 1)),
          dayOfWeek: dayOfWeek,
          label: row['label'] as String?,
          labelAr: row['label_ar'] as String?,
          workoutId: row['workout_id'] as String?,
          title: row['workout_title'] as String?,
          titleAr: row['workout_title_ar'] as String?,
          durationMinutes: jsonInt(row['duration_minutes']),
          exerciseCount: jsonInt(row['exercise_count']) ?? 0,
          done: (row['assignment_status'] as String?) == 'done',
          // The assignment is what the card and the row open. Without it the
          // session is a label, which is why tapping it did nothing.
          assignmentId: row['assignment_id'] as String?,
          muscles: _musclesOf(row['exercises']),
          firstStillUrl: _firstStill(row['exercises']),
        ));
      }
    }

    // The ones he built himself, from their own list: they carry the assignment
    // they open and the day they fall on.
    if (ownDays is List) {
      for (final entry in ownDays) {
        if (entry is! Map) continue;
        final row = entry.map((key, value) => MapEntry('$key', value));
        final raw = row['scheduled_for'];
        final date = raw is String && raw.length >= 10
            ? DateTime.tryParse(raw.substring(0, 10))
            : null;
        if (date == null) continue;
        sessions.add(PlanSession(
          date: DateTime(date.year, date.month, date.day),
          dayOfWeek: date.weekday,
          workoutId: row['workout_id'] as String?,
          title: row['workout_title'] as String?,
          titleAr: row['workout_title_ar'] as String?,
          durationMinutes: jsonInt(row['duration_minutes']),
          exerciseCount: jsonInt(row['exercise_count']) ?? 0,
          done: (row['assignment_status'] as String?) == 'done',
          assignmentId: row['assignment_id'] as String?,
          mine: true,
        ));
      }
      sessions.sort((a, b) => a.date.compareTo(b.date));
    }

    return WeekPlan(
      weekIndex: weekIndex,
      weeks: weeks,
      coachName: hasProgram ? program['coach_name'] as String? : null,
      programTitle: hasProgram ? program['title'] as String? : null,
      sessions: sessions,
    );
  }

  Map<String, dynamic> _map(Object? value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) return value.map((key, item) => MapEntry('$key', item));
    return const <String, dynamic>{};
  }
}
