import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/entities/week_plan.dart';
import 'week_plan_data_source.dart';

/// The client's program for the current week.
///
/// He reaches the program through the assignment he was sent: `program_id` on
/// `workout_assignments` names it, and `client_has_program()` is what lets him
/// read the program and its days at all. Every query selects named columns and
/// they run together; nothing here loads a table whole.
class WeekPlanRemoteDataSource implements WeekPlanDataSource {
  const WeekPlanRemoteDataSource(this._client);

  final SupabaseClient _client;

  @override
  Future<WeekPlan?> current({required DateTime today}) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) {
      throw StateError('No signed-in user; the plan screen needs one.');
    }
    final day = DateTime(today.year, today.month, today.day);

    final List<Map<String, dynamic>> assignments = await _client
        .from('workout_assignments')
        .select('program_id, sent_at, created_at')
        .eq('client_id', userId)
        .not('program_id', 'is', null)
        .order('created_at', ascending: false)
        .limit(1);
    if (assignments.isEmpty) return null;

    final programId = assignments.first['program_id'] as String;
    final sentRaw =
        (assignments.first['sent_at'] ?? assignments.first['created_at']) as String?;
    final sentAt = sentRaw == null ? day : DateTime.parse(sentRaw).toLocal();

    final programRows = await _client
        .from('training_programs')
        .select('id, title, weeks, coach_id')
        .eq('id', programId)
        .limit(1);
    if (programRows.isEmpty) return null;
    final program = programRows.first;
    final weeks = (program['weeks'] as num?)?.toInt() ?? 4;
    final weekIndex = _weekIndexFor(sentAt, day, weeks);

    final results = await Future.wait<Object?>([
      _days(programId, weekIndex),
      _coachName(program['coach_id'] as String?),
      _assignmentStatuses(userId),
    ]);
    final days = results[0] as List<Map<String, dynamic>>;
    final coachName = results[1] as String?;
    final statuses = results[2] as Map<String, Map<String, String>>;

    final workoutIds = <String>{
      for (final d in days)
        if (d['workout_id'] != null) d['workout_id'] as String,
    };
    final details = await Future.wait<Object?>([
      _workouts(workoutIds),
      _exerciseCounts(workoutIds),
    ]);
    final workouts = details[0] as Map<String, _WorkoutRow>;
    final counts = details[1] as Map<String, int>;

    final monday = day.subtract(Duration(days: day.weekday - 1));
    final sessions = <PlanSession>[
      for (final d in days)
        _session(
          day: d,
          monday: monday,
          workouts: workouts,
          counts: counts,
          statuses: statuses,
        ),
    ]..sort((a, b) => a.date.compareTo(b.date));

    return WeekPlan(
      weekIndex: weekIndex,
      weeks: weeks,
      coachName: coachName,
      programTitle: program['title'] as String?,
      sessions: sessions,
    );
  }

  PlanSession _session({
    required Map<String, dynamic> day,
    required DateTime monday,
    required Map<String, _WorkoutRow> workouts,
    required Map<String, int> counts,
    required Map<String, Map<String, String>> statuses,
  }) {
    final dayOfWeek = (day['day_of_week'] as num?)?.toInt() ?? 1;
    final date = monday.add(Duration(days: dayOfWeek - 1));
    final workoutId = day['workout_id'] as String?;
    final workout = workoutId == null ? null : workouts[workoutId];
    final status = workoutId == null
        ? null
        : statuses[_dateOnly(date)]?[workoutId];
    return PlanSession(
      date: date,
      dayOfWeek: dayOfWeek,
      label: day['label'] as String?,
      workoutId: workoutId,
      title: workout?.title ?? day['label'] as String?,
      durationMinutes: workout?.durationMinutes,
      exerciseCount: workoutId == null ? 0 : (counts[workoutId] ?? 0),
      done: status == 'done',
    );
  }

  Future<List<Map<String, dynamic>>> _days(String programId, int weekIndex) =>
      _client
          .from('program_days')
          .select('day_of_week, workout_id, label')
          .eq('program_id', programId)
          .eq('week_index', weekIndex)
          .order('day_of_week');

  Future<String?> _coachName(String? coachId) async {
    if (coachId == null) return null;
    List<Map<String, dynamic>> rows;
    try {
      rows = await _client
          .from('coaches')
          .select('display_name')
          .eq('id', coachId)
          .limit(1);
    } on PostgrestException catch (e) {
      if (e.code != '42703') rethrow;
      return null;
    }
    if (rows.isEmpty) return null;
    return rows.first['display_name'] as String?;
  }

  /// Every assignment this client has, keyed by scheduled date and workout, so
  /// a day can be shown as done without a query per day.
  Future<Map<String, Map<String, String>>> _assignmentStatuses(String userId) async {
    final List<Map<String, dynamic>> rows = await _client
        .from('workout_assignments')
        .select('workout_id, scheduled_for, status')
        .eq('client_id', userId);
    final map = <String, Map<String, String>>{};
    for (final row in rows) {
      final date = row['scheduled_for'] as String?;
      final workoutId = row['workout_id'] as String?;
      final status = row['status'] as String?;
      if (date == null || workoutId == null || status == null) continue;
      map.putIfAbsent(date, () => <String, String>{})[workoutId] = status;
    }
    return map;
  }

  Future<Map<String, _WorkoutRow>> _workouts(Set<String> ids) async {
    if (ids.isEmpty) return const {};
    final List<Map<String, dynamic>> rows = await _client
        .from('workouts')
        .select('id, title, duration_minutes')
        .inFilter('id', ids.toList());
    return {
      for (final row in rows)
        row['id'] as String: _WorkoutRow(
          title: row['title'] as String,
          durationMinutes: (row['duration_minutes'] as num?)?.toInt(),
        ),
    };
  }

  Future<Map<String, int>> _exerciseCounts(Set<String> ids) async {
    if (ids.isEmpty) return const {};
    final List<Map<String, dynamic>> rows = await _client
        .from('workout_exercises')
        .select('workout_id')
        .inFilter('workout_id', ids.toList());
    final counts = <String, int>{};
    for (final row in rows) {
      final id = row['workout_id'] as String?;
      if (id == null) continue;
      counts[id] = (counts[id] ?? 0) + 1;
    }
    return counts;
  }

  int _weekIndexFor(DateTime sentAt, DateTime today, int weeks) {
    final start = DateTime(sentAt.year, sentAt.month, sentAt.day);
    final elapsed = today.difference(start).inDays;
    final index = elapsed < 0 ? 1 : elapsed ~/ 7 + 1;
    return index > weeks ? weeks : index;
  }

  String _dateOnly(DateTime day) => '${day.year.toString().padLeft(4, '0')}-'
      '${day.month.toString().padLeft(2, '0')}-'
      '${day.day.toString().padLeft(2, '0')}';
}

class _WorkoutRow {
  const _WorkoutRow({required this.title, this.durationMinutes});

  final String title;
  final int? durationMinutes;
}
