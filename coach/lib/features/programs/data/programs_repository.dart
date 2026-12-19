import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/data/write_result.dart';

import '../domain/training_program.dart';

/// The coach's programs: the title, the weeks, and the day grid.
abstract class ProgramsRepository {
  Future<List<TrainingProgram>> loadPrograms();

  Future<TrainingProgram> loadProgram(String id);

  /// Creates a program and returns its id.
  Future<String> createProgram({
    required String title,
    required int weeks,
    String? goal,
    String? notes,
  });

  Future<void> updateProgram({
    required String id,
    required String title,
    required int weeks,
    String? goal,
    String? notes,
  });

  /// Writes the grid for the weeks it is given and removes rows that are no
  /// longer part of it, so a day turned back into a rest day disappears.
  Future<void> saveDays(String programId, List<ProgramDay> days);

  Future<void> deleteProgram(String id);
}

class SupabaseProgramsRepository implements ProgramsRepository {
  SupabaseProgramsRepository(this._db);

  final SupabaseClient _db;

  String get _coachId {
    final id = _db.auth.currentUser?.id;
    if (id == null) throw StateError('not signed in');
    return id;
  }

  @override
  Future<List<TrainingProgram>> loadPrograms() async {
    final coachId = _coachId;
    final rows = await _db
        .from('training_programs')
        .select('id, title, weeks, goal, notes, is_active, created_at')
        .eq('coach_id', coachId)
        .order('created_at', ascending: false);
    if (rows.isEmpty) return const [];

    final ids = [for (final row in rows) row['id'] as String];
    final results = await Future.wait<Object?>([
      _db
          .from('program_days')
          .select('program_id, week_index, day_of_week, label, workout_id')
          .inFilter('program_id', ids),
      _db
          .from('workout_assignments')
          .select('program_id, client_id')
          .eq('coach_id', coachId)
          .inFilter('program_id', ids),
      _db.from('workouts').select('id, title').eq('coach_id', coachId),
    ]);

    final days = results[0] as List<Map<String, dynamic>>;
    final assignments = results[1] as List<Map<String, dynamic>>;
    final workouts = {
      for (final row in results[2] as List<Map<String, dynamic>>)
        row['id'] as String: row['title'] as String,
    };

    return [
      for (final row in rows)
        TrainingProgram(
          id: row['id'] as String,
          title: row['title'] as String,
          weeks: (row['weeks'] as num?)?.toInt() ?? 4,
          goal: row['goal'] as String?,
          notes: row['notes'] as String?,
          createdAt: DateTime.tryParse((row['created_at'] as String?) ?? '')?.toLocal(),
          days: [
            for (final day in days)
              if (day['program_id'] == row['id'])
                ProgramDay(
                  weekIndex: (day['week_index'] as num).toInt(),
                  dayOfWeek: (day['day_of_week'] as num).toInt(),
                  label: day['label'] as String?,
                  workoutId: day['workout_id'] as String?,
                  workoutTitle: workouts[day['workout_id']],
                ),
          ],
          assignedClients: {
            for (final a in assignments)
              if (a['program_id'] == row['id']) a['client_id'],
          }.length,
          isActive: row['is_active'] != false,
        ),
    ];
  }

  @override
  Future<TrainingProgram> loadProgram(String id) async {
    final all = await loadPrograms();
    return all.firstWhere((p) => p.id == id, orElse: () => throw StateError('program not found'));
  }

  @override
  Future<String> createProgram({
    required String title,
    required int weeks,
    String? goal,
    String? notes,
  }) async {
    final row = await _db
        .from('training_programs')
        .insert({
          'coach_id': _coachId,
          'title': title,
          'weeks': weeks,
          if (goal != null && goal.isNotEmpty) 'goal': goal,
          if (notes != null && notes.isNotEmpty) 'notes': notes,
        })
        .select('id')
        .single();
    return row['id'] as String;
  }

  @override
  Future<void> updateProgram({
    required String id,
    required String title,
    required int weeks,
    String? goal,
    String? notes,
  }) async {
    await requireWritten(
      _db.from('training_programs').update({
        'title': title,
        'weeks': weeks,
        'goal': (goal == null || goal.isEmpty) ? null : goal,
        'notes': (notes == null || notes.isEmpty) ? null : notes,
      }).eq('id', id).select('id'),
      'the program',
    );
  }

  @override
  Future<void> saveDays(String programId, List<ProgramDay> days) async {
    // Rows for days that are now rest days are removed, not left behind: a rest
    // day must be the absence of a row, not a row with an old workout in it.
    final keep = <String>{
      for (final day in days)
        if (!day.isRest) '${day.weekIndex}-${day.dayOfWeek}',
    };
    final existing = await _db
        .from('program_days')
        .select('week_index, day_of_week')
        .eq('program_id', programId);
    for (final row in existing) {
      final key = '${(row['week_index'] as num).toInt()}-${(row['day_of_week'] as num).toInt()}';
      if (!keep.contains(key)) {
        await _db
            .from('program_days')
            .delete()
            .eq('program_id', programId)
            .eq('week_index', (row['week_index'] as num).toInt())
            .eq('day_of_week', (row['day_of_week'] as num).toInt());
      }
    }

    final rows = [
      for (final day in days)
        if (!day.isRest)
          {
            'program_id': programId,
            'week_index': day.weekIndex,
            'day_of_week': day.dayOfWeek,
            'workout_id': day.workoutId,
            'label': day.label,
          },
    ];
    if (rows.isEmpty) return;
    await _db.from('program_days').upsert(rows, onConflict: 'program_id,week_index,day_of_week');
  }

  @override
  Future<void> deleteProgram(String id) async {
    await requireWritten(
      _db.from('training_programs').delete().eq('id', id).select('id'),
      'the program',
    );
  }
}
