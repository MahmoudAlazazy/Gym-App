import 'package:fit_club_coach/core/utils/app_clock.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/error/app_exception.dart';
import '../domain/coach_session.dart';

/// Putting a session on a client's calendar.
abstract class AssignmentsRepository {
  Future<List<Assignment>> loadForDay(DateTime day);

  Future<List<Assignment>> loadUpcoming({int limit = 20});

  Future<void> assign({
    required String clientId,
    required String workoutId,
    DateTime? date,
    String? programId,
  });
}

class SupabaseAssignmentsRepository implements AssignmentsRepository {
  SupabaseAssignmentsRepository(this._db);

  final SupabaseClient _db;

  String get _coachId {
    final id = _db.auth.currentUser?.id;
    if (id == null) {
      throw const AppException('Your session ended. Sign in again.', code: 'session_expired');
    }
    return id;
  }

  @override
  Future<List<Assignment>> loadForDay(DateTime day) async {
    final all = await loadUpcoming(limit: 60);
    final start = DateTime(day.year, day.month, day.day);
    final end = start.add(const Duration(days: 1));
    return all
        .where((a) => !a.scheduledFor.isBefore(start) && a.scheduledFor.isBefore(end))
        .toList();
  }

  @override
  Future<List<Assignment>> loadUpcoming({int limit = 20}) async {
    final coachId = _coachId;
    final today = AppClock.now();
    final from = _day(DateTime(today.year, today.month, today.day));
    final rows = await _db
        .from('workout_assignments')
        .select('id, client_id, workout_id, program_id, scheduled_for, status, sent_at')
        .eq('coach_id', coachId)
        .gte('scheduled_for', from)
        .order('scheduled_for')
        .limit(limit);
    if (rows.isEmpty) return const [];

    final clientIds = {for (final row in rows) row['client_id'] as String};
    final workoutIds = <String>{
      for (final row in rows)
        if (row['workout_id'] != null) row['workout_id'] as String,
    };
    final programIds = <String>{
      for (final row in rows)
        if (row['program_id'] != null) row['program_id'] as String,
    };

    final results = await Future.wait<Object?>([
      _db.from('profiles').select('id, full_name').inFilter('id', clientIds.toList()),
      workoutIds.isEmpty
          ? Future.value(const <Map<String, dynamic>>[])
          : _db.from('workouts').select('id, title').inFilter('id', workoutIds.toList()),
      programIds.isEmpty
          ? Future.value(const <Map<String, dynamic>>[])
          : _db
              .from('training_programs')
              .select('id, title')
              .inFilter('id', programIds.toList()),
    ]);
    final names = {
      for (final row in results[0] as List<Map<String, dynamic>>)
        row['id'] as String: (row['full_name'] as String?) ?? '',
    };
    final workouts = {
      for (final row in results[1] as List<Map<String, dynamic>>)
        row['id'] as String: row['title'] as String,
    };
    final programs = {
      for (final row in results[2] as List<Map<String, dynamic>>)
        row['id'] as String: row['title'] as String,
    };

    return [
      for (final row in rows)
        Assignment(
          id: row['id'] as String,
          clientId: row['client_id'] as String,
          clientName: names[row['client_id']] ?? '',
          title: workouts[row['workout_id']] ?? '',
          scheduledFor: DateTime.parse(row['scheduled_for'] as String),
          status: (row['status'] as String?) ?? 'scheduled',
          programId: row['program_id'] as String?,
          programTitle: programs[row['program_id']],
          sent: row['sent_at'] != null,
        ),
    ];
  }

  @override
  Future<void> assign({
    required String clientId,
    required String workoutId,
    DateTime? date,
    String? programId,
  }) async {
    final when = date ?? AppClock.now();
    await _db.from('workout_assignments').insert({
      'coach_id': _coachId,
      'client_id': clientId,
      'workout_id': workoutId,
      if (programId != null) 'program_id': programId,
      'scheduled_for': _day(when),
      'status': 'scheduled',
      'sent_at': AppClock.now().toUtc().toIso8601String(),
    });
  }

  static String _day(DateTime day) =>
      '${day.year.toString().padLeft(4, '0')}-${day.month.toString().padLeft(2, '0')}-'
      '${day.day.toString().padLeft(2, '0')}';
}
