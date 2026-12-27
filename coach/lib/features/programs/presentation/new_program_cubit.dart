import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/program_draft.dart';
import '../domain/program_saver.dart';

/// What the screen has to tell the coach, in words it owns.
enum NewProgramProblem {
  /// The build has no catalogue, so there is nothing to pick from.
  catalogueNeedsServer,

  /// The programme has no name.
  needsName,

  /// A day has no exercise on it.
  needsExercise,

  /// Nothing was written.
  saveFailed,

  /// The programme was written but its days were not.
  daysNotSaved,
}

/// The programme being written: its name, its weeks, its days, and the state of
/// the save.
class NewProgramState {
  const NewProgramState({
    required this.draft,
    this.saving = false,
    this.problem,
    this.error,
  });

  final ProgramDraft draft;
  final bool saving;

  /// What went wrong, if anything, and the failure behind it when there was one
  /// so the screen can put the server's own words in the sentence.
  final NewProgramProblem? problem;
  final Object? error;

  NewProgramState copyWith({
    ProgramDraft? draft,
    bool? saving,
    NewProgramProblem? problem,
    Object? error,
    bool clearProblem = false,
  }) =>
      NewProgramState(
        draft: draft ?? this.draft,
        saving: saving ?? this.saving,
        problem: clearProblem ? null : (problem ?? this.problem),
        error: clearProblem ? null : (error ?? this.error),
      );
}

/// The rules about what a complete programme is, and the order it is stored in,
/// live in the draft and the saver. This holds the draft while it is being
/// written, so the screen is a view of it rather than its owner.
class NewProgramCubit extends Cubit<NewProgramState> {
  NewProgramCubit({ProgramDraft? draft})
      : super(NewProgramState(draft: draft ?? ProgramDraft()));

  ProgramDraft get draft => state.draft;

  void setWeeks(int weeks) {
    if (weeks < 1 || weeks > 52) return;
    draft.weeks = weeks;
    emit(state.copyWith(draft: draft));
  }

  void setDayCount(int count) {
    draft.setDayCount(count);
    emit(state.copyWith(draft: draft));
  }

  void addExercises(int dayIndex, List<dynamic> picked) {
    // The picker hands back catalogue exercises; the draft is what knows how to
    // turn them into a day's rows.
    draft.addExercises(dayIndex, picked.cast());
    emit(state.copyWith(draft: draft));
  }

  /// The same removal, for a chip that already holds its day.
  void removeExerciseFrom(DayDraft day, int exerciseIndex) {
    day.exercises.removeAt(exerciseIndex);
    emit(state.copyWith(draft: draft));
  }

  void removeExercise(int dayIndex, int exerciseIndex) {
    draft.days[dayIndex].exercises.removeAt(exerciseIndex);
    emit(state.copyWith(draft: draft));
  }

  void editExercise(
    DayDraft day,
    int index, {
    required int sets,
    required String reps,
    required int rest,
  }) {
    final row = day.exercises[index];
    row.sets = sets;
    row.reps = reps.trim().isEmpty ? row.reps : reps.trim();
    row.rest = rest;
    emit(state.copyWith(draft: draft));
  }

  void catalogueMissing() =>
      emit(state.copyWith(problem: NewProgramProblem.catalogueNeedsServer));

  /// Writes the programme in the order the data needs it: the programme, then
  /// one session per day, then the grid. [dayLabel] is the screen's, because the
  /// label is language.
  Future<ProgramSaveResult> save({
    required ProgramSaver saver,
    required String title,
    required String notes,
    required String Function(int index) dayLabel,
  }) async {
    if (state.saving) return ProgramSaveResult.notStarted;
    draft.title = title;
    draft.notes = notes;
    final problem = draft.problem;
    if (problem != null) {
      emit(state.copyWith(
        problem: problem == ProgramDraftProblem.needsName
            ? NewProgramProblem.needsName
            : NewProgramProblem.needsExercise,
      ));
      return ProgramSaveResult.notStarted;
    }
    emit(state.copyWith(saving: true, clearProblem: true));
    final outcome = await saver.save(draft, dayLabel: dayLabel);
    switch (outcome.result) {
      case ProgramSaveResult.saved:
        emit(state.copyWith(saving: false, clearProblem: true));
      case ProgramSaveResult.notStarted:
        emit(state.copyWith(
          saving: false,
          problem: NewProgramProblem.saveFailed,
          error: outcome.error,
        ));
      case ProgramSaveResult.partlySaved:
        emit(state.copyWith(
          saving: false,
          problem: NewProgramProblem.daysNotSaved,
          error: outcome.error,
        ));
    }
    return outcome.result;
  }
}
