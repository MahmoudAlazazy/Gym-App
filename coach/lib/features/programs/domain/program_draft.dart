import '../../catalogue/domain/catalogue_exercise.dart';
import '../../sessions/domain/coach_session.dart';

/// One exercise as the coach is drafting it: the catalogue entry it came from
/// plus the numbers he set.
class ExerciseDraft {
  ExerciseDraft(this.exercise, {this.sets = 3, this.reps = '10', this.rest = 60});

  final CatalogueExercise exercise;
  int sets;
  String reps;
  int rest;

  /// The row the sessions API stores. A catalogue entry with no id still names
  /// the movement, so the session keeps the name and loses only the link.
  SessionExercise toSessionExercise() => SessionExercise(
        catalogueId: exercise.id.isEmpty ? null : exercise.id,
        name: exercise.name,
        sets: sets,
        reps: reps,
        restSeconds: rest,
        targetMuscle: exercise.targetMuscle,
        mediaPath: exercise.mediaPath,
      );
}

/// One day of a programme being drafted.
class DayDraft {
  DayDraft({this.name = ''});

  String name;
  final List<ExerciseDraft> exercises = <ExerciseDraft>[];
}

/// Why a programme cannot be saved yet.
enum ProgramDraftProblem {
  /// The name is shorter than two characters: nothing to list it by.
  needsName,

  /// No day has an exercise: a programme with no training in it is not one.
  needsExercise,
}

/// A programme as it is being written: the name, how long it runs, and the days
/// that carry exercises.
///
/// This is the rule-bearing half of the new-programme screen, out of the widget:
/// what a complete programme is, and what a day becomes when it is stored. The
/// screen keeps what a screen keeps - controllers, spinners, the sheet it opens -
/// and asks this whether the draft can be saved.
class ProgramDraft {
  ProgramDraft({
    this.title = '',
    this.notes = '',
    this.weeks = 4,
    List<DayDraft>? days,
  }) : days = days ?? [DayDraft(), DayDraft(), DayDraft()];

  String title;
  String notes;
  int weeks;
  final List<DayDraft> days;

  /// The days that have something on them, with their position in the week.
  /// A day the coach opened and left empty is not a training day.
  List<(int, DayDraft)> get filledDays {
    final filled = <(int, DayDraft)>[];
    for (var i = 0; i < days.length; i++) {
      if (days[i].exercises.isNotEmpty) filled.add((i, days[i]));
    }
    return filled;
  }

  int get addedDayCount => filledDays.length;

  /// What is missing, or null when the draft can be saved. The order matters:
  /// a missing name is fixed before a missing exercise.
  ProgramDraftProblem? get problem {
    if (title.trim().length < 2) return ProgramDraftProblem.needsName;
    if (filledDays.isEmpty) return ProgramDraftProblem.needsExercise;
    return null;
  }

  /// Grows or shrinks the week. Shrinking drops the days at the end, which is
  /// what the stepper means; the coach sees them go.
  void setDayCount(int count) {
    while (days.length > count) {
      days.removeLast();
    }
    while (days.length < count) {
      days.add(DayDraft());
    }
  }

  /// Adds the picked exercises to a day, skipping ones it already has: the same
  /// movement twice in one session is a mistake, not a superset.
  int addExercises(int dayIndex, Iterable<CatalogueExercise> picked) {
    final day = days[dayIndex];
    var added = 0;
    for (final exercise in picked) {
      if (day.exercises.any((row) => row.exercise.id == exercise.id)) continue;
      day.exercises.add(ExerciseDraft(exercise));
      added++;
    }
    return added;
  }

  /// The title a stored session gets: the programme's name and the day, so a
  /// session is recognisable in the list it lands in.
  String sessionTitle(int dayIndex, String dayWord) {
    final label = days[dayIndex].name.trim();
    return label.isEmpty ? '${title.trim()} · $dayWord' : '${title.trim()} · $label';
  }
}
