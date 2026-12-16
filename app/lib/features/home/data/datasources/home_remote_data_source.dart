import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/energy_estimate.dart';
import '../../domain/entities/home_overview.dart';
import 'home_data_source.dart';

/// The five reads behind the home screen: the profile name and weekly target,
/// the active subscription's coach, today's assignment, its exercise count, and
/// the logged days the progress ring is built from.
///
/// They run together and every one selects only the columns it needs. Calories
/// are not in this list because nothing records them: the app has no MET table
/// and no wearable, so the screen says so instead of inventing a number.
class HomeRemoteDataSource implements HomeDataSource {
  const HomeRemoteDataSource(this._client);

  final SupabaseClient _client;

  @override
  Future<HomeOverview> load({required DateTime today}) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) {
      throw StateError('No signed-in user; the home screen needs one.');
    }
    final day = DateTime(today.year, today.month, today.day);
    final results = await Future.wait<Object?>([
      _profile(userId),
      _coach(userId),
      _todayAssignment(userId, day),
      _loggedDays(userId, day),
      _weekKcal(userId, day),
    ]);
    final profile = results[0] as _ProfileRow?;
    final coach = results[1] as CoachSummary?;
    final assignment = results[2] as _AssignmentRow?;
    final logged = results[3] as List<DateTime>;
    final weekKcal = results[4] as int?;

    TodayWorkout? todayWorkout;
    if (assignment != null) {
      final workout = await _workout(assignment.workoutId);
      if (workout != null) {
        todayWorkout = TodayWorkout(
          assignmentId: assignment.id,
          workoutId: assignment.workoutId,
          title: workout.title,
          level: workout.level,
          durationMinutes: workout.durationMinutes,
          exerciseCount: await _exerciseCount(assignment.workoutId),
        );
      }
    }

    return HomeOverview(
      firstName: profile?.firstName,
      avatarUrl: profile?.avatarUrl,
      coach: coach,
      today: todayWorkout,
      progress: _progress(logged, day, profile?.daysPerWeek, weekKcal),
    );
  }

  Future<_ProfileRow?> _profile(String userId) async {
    List<Map<String, dynamic>> rows;
    try {
      rows = await _client
          .from('profiles')
          .select('full_name, days_per_week, avatar_url')
          .eq('id', userId)
          .limit(1);
    } on PostgrestException catch (e) {
      if (e.code != '42703') rethrow;
      rows = await _client
          .from('profiles')
          .select('full_name, avatar_url')
          .eq('id', userId)
          .limit(1);
    }
    if (rows.isEmpty) return null;
    return _ProfileRow(
      firstName: _firstNameOf(rows.first['full_name'] as String?),
      daysPerWeek: (rows.first['days_per_week'] as num?)?.toInt(),
      avatarUrl: rows.first['avatar_url'] as String?,
    );
  }

  Future<CoachSummary?> _coach(String userId) async {
    final List<Map<String, dynamic>> subs = await _client
        .from('subscriptions')
        .select('coach_id')
        .eq('client_id', userId)
        .eq('status', 'active')
        .limit(1);
    if (subs.isEmpty) return null;
    final coachId = subs.first['coach_id'] as String;
    List<Map<String, dynamic>> rows;
    try {
      rows = await _client
          .from('coaches')
          .select('id, display_name, headline')
          .eq('id', coachId)
          .limit(1);
    } on PostgrestException catch (e) {
      if (e.code != '42703') rethrow;
      rows = await _client
          .from('coaches')
          .select('id, headline')
          .eq('id', coachId)
          .limit(1);
    }
    if (rows.isEmpty) return null;
    return CoachSummary(
      id: rows.first['id'] as String,
      name: rows.first['display_name'] as String?,
      headline: rows.first['headline'] as String?,
      avatarUrl: await _coachAvatar(coachId),
    );
  }

  /// The coach's photo lives on his profile, not on the coaches table. A
  /// subscribed client may read his own coach's profile, so this is one small
  /// read; a coach with no photo returns null and the card draws his initial.
  Future<String?> _coachAvatar(String coachId) async {
    try {
      final rows = await _client
          .from('profiles')
          .select('avatar_url')
          .eq('id', coachId)
          .limit(1);
      if (rows.isEmpty) return null;
      return rows.first['avatar_url'] as String?;
    } on PostgrestException {
      return null;
    }
  }

  Future<_AssignmentRow?> _todayAssignment(String userId, DateTime day) async {
    final List<Map<String, dynamic>> rows = await _client
        .from('workout_assignments')
        .select('id, workout_id')
        .eq('client_id', userId)
        .eq('scheduled_for', _dateOnly(day))
        .order('created_at')
        .limit(1);
    if (rows.isEmpty) return null;
    return _AssignmentRow(
      id: rows.first['id'] as String,
      workoutId: rows.first['workout_id'] as String,
    );
  }

  Future<_WorkoutRow?> _workout(String workoutId) async {
    final List<Map<String, dynamic>> rows = await _client
        .from('workouts')
        .select('id, title, level, duration_minutes')
        .eq('id', workoutId)
        .limit(1);
    if (rows.isEmpty) return null;
    return _WorkoutRow(
      title: rows.first['title'] as String,
      level: rows.first['level'] as String?,
      durationMinutes: (rows.first['duration_minutes'] as num?)?.toInt(),
    );
  }

  Future<int> _exerciseCount(String workoutId) async {
    final List<Map<String, dynamic>> rows = await _client
        .from('workout_exercises')
        .select('id')
        .eq('workout_id', workoutId);
    return rows.length;
  }

  /// The days with at least one logged set in the last four weeks, as local
  /// dates, newest first.
  Future<List<DateTime>> _loggedDays(String userId, DateTime day) async {
    final since = day.subtract(const Duration(days: 27));
    final List<Map<String, dynamic>> rows = await _client
        .from('workout_logs')
        .select('completed_at')
        .eq('client_id', userId)
        .gte('completed_at', since.toIso8601String())
        .order('completed_at', ascending: false);
    final days = <DateTime>{};
    for (final row in rows) {
      final raw = row['completed_at'] as String?;
      if (raw == null) continue;
      final stamp = DateTime.parse(raw).toLocal();
      days.add(DateTime(stamp.year, stamp.month, stamp.day));
    }
    return days.toList()..sort((a, b) => b.compareTo(a));
  }

  /// The week's active energy, summed from the sessions the client logged.
  ///
  /// The method is openGym's: each completed set counts at its exercise's MET,
  /// nudged by how hard it felt, over its share of the session's own window,
  /// minus the MET the body burns sitting still. Nothing is stored, so a
  /// correction to a log corrects the number.
  Future<int?> _weekKcal(String userId, DateTime day) async {
    final monday = day.subtract(Duration(days: day.weekday - 1));
    final sunday = monday.add(const Duration(days: 6));

    final List<Map<String, dynamic>> assignments = await _client
        .from('workout_assignments')
        .select('id, workout_id')
        .eq('client_id', userId)
        .gte('scheduled_for', _dateOnly(monday))
        .lte('scheduled_for', _dateOnly(sunday));
    if (assignments.isEmpty) return null;

    final workoutOf = <String, String>{};
    for (final row in assignments) {
      final id = row['id'] as String?;
      final workoutId = row['workout_id'] as String?;
      if (id != null && workoutId != null) workoutOf[id] = workoutId;
    }

    final List<Map<String, dynamic>> logs = await _client
        .from('workout_logs')
        .select('assignment_id, exercise_id, rpe, completed_at')
        .eq('client_id', userId)
        .inFilter('assignment_id', workoutOf.keys.toList());
    if (logs.isEmpty) return null;

    final metByExercise = await _metByExercise(workoutOf);
    final weight = await _bodyWeight(userId);

    var total = 0;
    var any = false;
    for (final assignmentId in workoutOf.keys) {
      final mine =
          logs.where((l) => l['assignment_id'] == assignmentId).toList();
      if (mine.isEmpty) continue;
      final stamps = <DateTime>[
        for (final row in mine)
          if (row['completed_at'] != null)
            DateTime.parse(row['completed_at'] as String).toLocal(),
      ]..sort();
      if (stamps.isEmpty) continue;
      final window = stamps.last.difference(stamps.first);
      final sets = <SetEffort>[
        for (final row in mine)
          SetEffort(
            met: metByExercise[row['exercise_id'] as String?] ??
                metByCategory['strength']!,
            rpe: (row['rpe'] as num?)?.toInt(),
          ),
      ];
      final kcal = estimateKcal(bodyKg: weight, window: window, sets: sets);
      if (kcal == null) continue;
      total += kcal;
      any = true;
    }
    return any ? total : null;
  }

  /// MET for each `workout_exercises.id` in the week, through its catalogue
  /// link. A project that has not added the link yet, or an exercise the coach
  /// typed in by hand, counts as strength training, which is what openGym does
  /// for a lifted session.
  Future<Map<String, double>> _metByExercise(
      Map<String, String> workoutOf) async {
    final List<Map<String, dynamic>> exercises;
    try {
      exercises = await _client
          .from('workout_exercises')
          .select('id, catalogue_id')
          .inFilter('workout_id', workoutOf.values.toSet().toList());
    } on PostgrestException catch (e) {
      if (e.code != '42703') rethrow;
      return const {};
    }
    final catalogueOf = <String, String>{};
    for (final row in exercises) {
      final id = row['id'] as String?;
      final catalogueId = row['catalogue_id'] as String?;
      if (id != null && catalogueId != null) catalogueOf[id] = catalogueId;
    }
    if (catalogueOf.isEmpty) return const {};

    final List<Map<String, dynamic>> catalogue;
    try {
      catalogue = await _client
          .from('exercise_catalogue')
          .select('id, met_value')
          .inFilter('id', catalogueOf.values.toSet().toList());
    } on PostgrestException catch (e) {
      if (e.code != '42703') return const {};
      rethrow;
    }
    final metOf = <String, double>{};
    for (final row in catalogue) {
      final id = row['id'] as String?;
      final met = (row['met_value'] as num?)?.toDouble();
      if (id != null && met != null) metOf[id] = met;
    }
    return {
      for (final entry in catalogueOf.entries)
        if (metOf[entry.value] != null) entry.key: metOf[entry.value]!,
    };
  }

  /// The client's own weight, for the estimate. Null means the profile has none
  /// and the estimate falls back to openGym's 75 kg.
  Future<double?> _bodyWeight(String userId) async {
    try {
      final List<Map<String, dynamic>> rows = await _client
          .from('current_goal_profile')
          .select('weight_kg')
          .eq('client_id', userId)
          .limit(1);
      if (rows.isEmpty) return null;
      return (rows.first['weight_kg'] as num?)?.toDouble();
    } on PostgrestException catch (e) {
      if (e.code == '42P01' || e.code == '42703' || e.code == 'PGRST205')
        return null;
      rethrow;
    }
  }

  WeeklyProgress _progress(
      List<DateTime> logged, DateTime day, int? targetDays, int? kcal) {
    final monday = day.subtract(Duration(days: day.weekday - 1));
    final thisWeek = logged.where((d) => !d.isBefore(monday)).length;

    var streak = 0;
    var cursor = day;
    while (logged.contains(cursor)) {
      streak += 1;
      cursor = cursor.subtract(const Duration(days: 1));
    }

    return WeeklyProgress(
      completedDays: thisWeek,
      targetDays: targetDays,
      streakDays: streak,
      caloriesKcal: kcal,
    );
  }

  String? _firstNameOf(String? fullName) {
    final name = fullName?.trim();
    if (name == null || name.isEmpty) return null;
    return name.split(RegExp(r'\s+')).first;
  }

  String _dateOnly(DateTime day) => '${day.year.toString().padLeft(4, '0')}-'
      '${day.month.toString().padLeft(2, '0')}-'
      '${day.day.toString().padLeft(2, '0')}';
}

class _ProfileRow {
  const _ProfileRow({this.firstName, this.daysPerWeek, this.avatarUrl});

  final String? firstName;
  final int? daysPerWeek;
  final String? avatarUrl;
}

class _AssignmentRow {
  const _AssignmentRow({required this.id, required this.workoutId});

  final String id;
  final String workoutId;
}

class _WorkoutRow {
  const _WorkoutRow({required this.title, this.level, this.durationMinutes});

  final String title;
  final String? level;
  final int? durationMinutes;
}
