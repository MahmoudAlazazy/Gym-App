import '../../../core/observability/app_log.dart';
import '../../sessions/data/sessions_repository.dart';
import '../data/programs_repository.dart';
import 'program_draft.dart';
import 'training_program.dart';

/// What a save did, and what went wrong when it did not finish.
class ProgramSaveOutcome {
  const ProgramSaveOutcome(this.result, [this.error]);

  final ProgramSaveResult result;

  /// The failure the API raised, kept so the screen can say what happened
  /// instead of a sentence written here that cannot see the code.
  final Object? error;
}

/// What a save did.
enum ProgramSaveResult {
  /// Every step landed: the programme, its sessions and the day grid.
  saved,

  /// The programme was not created, so nothing was stored at all.
  notStarted,

  /// The programme exists but a day or the grid did not land. The screen says
  /// so instead of reporting a save that did not happen; what was written stays
  /// written, and the coach can fix the day and save again.
  partlySaved,
}

/// Writes a drafted programme in the order the data needs.
///
/// The programme first, then one session per training day, then the grid that
/// points each day at its session. This lived inside the screen, where the order
/// could only be tested by driving a form; here a fake repository proves the
/// order, the partial failure and the day numbering without a widget.
class ProgramSaver {
  const ProgramSaver({required this.programs, required this.sessions});

  final ProgramsRepository programs;
  final SessionsRepository sessions;

  /// [dayLabel] names a day in a session title ("Day 1", "يوم 1") in the coach's
  /// language; the caller owns the words.
  Future<ProgramSaveOutcome> save(ProgramDraft draft,
      {required String Function(int dayIndex) dayLabel}) async {
    final days = draft.filledDays;
    final String programId;
    try {
      programId = await programs.createProgram(
        title: draft.title.trim(),
        weeks: draft.weeks,
        notes: draft.notes.trim().isEmpty ? null : draft.notes.trim(),
      );
    } catch (error, stack) {
      AppLog.warn('program_saver', error, stack);
      return ProgramSaveOutcome(ProgramSaveResult.notStarted, error);
    }

    try {
      final grid = <ProgramDay>[];
      for (final (index, day) in days) {
        final workoutId = await sessions.saveSession(
          title: draft.sessionTitle(index, dayLabel(index)),
          level: 'intermediate',
          exercises: [for (final exercise in day.exercises) exercise.toSessionExercise()],
        );
        grid.add(ProgramDay(
          weekIndex: 1,
          dayOfWeek: index + 1,
          label: day.name.trim().isEmpty ? null : day.name.trim(),
          workoutId: workoutId,
        ));
      }
      await programs.saveDays(programId, grid);
      return const ProgramSaveOutcome(ProgramSaveResult.saved);
    } catch (error, stack) {
      AppLog.warn('program_saver', error, stack);
      return ProgramSaveOutcome(ProgramSaveResult.partlySaved, error);
    }
  }
}
