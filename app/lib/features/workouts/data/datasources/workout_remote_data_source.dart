import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/entities/workout_draft.dart';
import '../../domain/repositories/session_repository.dart';

/// Writes the coach's work: workouts, programs, assignments. Reads back what
/// the client was given and records what he did.
class WorkoutRemoteDataSource {
  WorkoutRemoteDataSource(this._client);

  final SupabaseClient _client;

  String get _uid {
    final user = _client.auth.currentUser;
    if (user == null) throw StateError('Not signed in');
    return user.id;
  }

  Future<String> createWorkout(WorkoutDraft draft) async {
    final workout = await _client
        .from('workouts')
        .insert({
          'coach_id': _uid,
          'title': draft.title,
          'level': draft.level,
          'duration_minutes': draft.durationMinutes,
          'is_template': true,
        })
        .select('id')
        .single();
    final workoutId = workout['id'] as String;

    if (draft.items.isNotEmpty) {
      await _client.from('workout_exercises').insert([
        for (var i = 0; i < draft.items.length; i++)
          {
            'workout_id': workoutId,
            'catalogue_id': draft.items[i].catalogueId,
            'name': draft.items[i].name,
            'sets': draft.items[i].sets,
            'reps': draft.items[i].reps,
            'rest_seconds': draft.items[i].restSeconds,
            'notes': draft.items[i].notes,
            'position_index': i,
          },
      ]);
    }
    return workoutId;
  }

  Future<List<({String id, String title, int exerciseCount})>> myWorkouts() async {
    final rows = await _client
        .from('workouts')
        .select('id, title, workout_exercises(count)')
        .eq('coach_id', _uid)
        .order('created_at', ascending: false);
    return rows.map((r) {
      final counts = r['workout_exercises'] as List<dynamic>?;
      final first = counts == null || counts.isEmpty ? null : counts.first;
      final count = first is Map<String, dynamic> ? (first['count'] as int? ?? 0) : 0;
      return (id: r['id'] as String, title: r['title'] as String, exerciseCount: count);
    }).toList();
  }

  Future<String> createProgram(ProgramDraft draft) async {
    final program = await _client
        .from('training_programs')
        .insert({
          'coach_id': _uid,
          'title': draft.title,
          'weeks': draft.weeks,
          'goal': draft.goal,
          'notes': draft.notes,
        })
        .select('id')
        .single();
    final programId = program['id'] as String;

    if (draft.days.isNotEmpty) {
      await _client.from('program_days').insert([
        for (final d in draft.days)
          {
            'program_id': programId,
            'week_index': d.weekIndex,
            'day_of_week': d.dayOfWeek,
            'workout_id': d.workoutId,
            'label': d.label,
          },
      ]);
    }
    return programId;
  }

  /// Turns the program's days into dated assignments for one client and marks
  /// them sent. Rest days (no workout) produce no assignment.
  Future<void> assignProgram({
    required String programId,
    required String clientId,
    required DateTime startDate,
  }) async {
    final days = await _client
        .from('program_days')
        .select('week_index, day_of_week, workout_id')
        .eq('program_id', programId)
        .not('workout_id', 'is', null);

    final start = DateTime(startDate.year, startDate.month, startDate.day);
    final rows = <Map<String, dynamic>>[];
    for (final d in days) {
      final week = (d['week_index'] as int?) ?? 1;
      final dow = d['day_of_week'] as int;
      final offset = (week - 1) * 7 + (dow - start.weekday);
      final scheduled = start.add(Duration(days: offset));
      rows.add({
        'workout_id': d['workout_id'],
        'client_id': clientId,
        'coach_id': _uid,
        'scheduled_for': scheduled.toIso8601String().substring(0, 10),
        'program_id': programId,
        'sent_at': DateTime.now().toUtc().toIso8601String(),
        'status': 'scheduled',
        // No note: workout_assignments has no such column on the live project,
        // and no screen reads one. Sending it failed the whole assign with 42703.
      });
    }
    if (rows.isEmpty) return;
    await _client.from('workout_assignments').upsert(
          rows,
          onConflict: 'client_id,workout_id,scheduled_for',
          ignoreDuplicates: true,
        );
  }

  Future<List<AssignedSession>> myAssignments({int limit = 30}) async {
    final rows = await _client
        .from('workout_assignments')
        .select('id, workout_id, scheduled_for, status, '
            'workouts(title, workout_exercises(id, name, sets, reps, rest_seconds, catalogue_id, media_url, position_index))')
        .eq('client_id', _uid)
        .order('scheduled_for', ascending: false)
        .limit(limit);

    return rows.map((r) {
      final workout = r['workouts'] as Map<String, dynamic>?;
      final raw = (workout?['workout_exercises'] as List?) ?? const [];
      final exercises = raw
          .map((e) {
            final m = e as Map<String, dynamic>;
            return AssignedExercise(
              id: m['id'] as String,
              name: m['name'] as String,
              sets: m['sets'] as int? ?? 3,
              reps: m['reps'] as String? ?? '10',
              restSeconds: m['rest_seconds'] as int? ?? 60,
              catalogueId: m['catalogue_id'] as String?,
              mediaUrl: m['media_url'] as String?,
            );
          })
          .toList()
        ..sort((a, b) => a.id.compareTo(b.id));

      return AssignedSession(
        assignmentId: r['id'] as String,
        workoutId: r['workout_id'] as String,
        title: (workout?['title'] as String?) ?? 'Workout',
        scheduledFor: DateTime.parse(r['scheduled_for'] as String),
        status: r['status'] as String? ?? 'scheduled',
        exercises: exercises,
      );
    }).toList();
  }

  Future<void> logSet({
    required String assignmentId,
    required String workoutExerciseId,
    required int setNumber,
    int? reps,
    double? weightKg,
    bool skipped = false,
  }) async {
    // A set that was not done has no log row to write: workout_logs has no
    // `skipped` column on the live project, and the exercise's own status row
    // already records that it was skipped.
    if (skipped) return;
    await _client.from('workout_logs').insert({
      'assignment_id': assignmentId,
      'exercise_id': workoutExerciseId,
      'client_id': _uid,
      'set_number': setNumber,
      'reps': reps,
      'weight_kg': weightKg,
    });
  }

  Future<void> setExerciseStatus({
    required String assignmentId,
    required String workoutExerciseId,
    required String status,
  }) async {
    await _client.from('workout_exercise_status').upsert({
      'assignment_id': assignmentId,
      'workout_exercise_id': workoutExerciseId,
      'client_id': _uid,
      'status': status,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    }, onConflict: 'assignment_id,workout_exercise_id');
  }
}
