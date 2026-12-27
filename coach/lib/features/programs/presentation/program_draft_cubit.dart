import 'package:flutter_bloc/flutter_bloc.dart';

import '../../sessions/domain/coach_session.dart';
import '../domain/training_program.dart';

/// The programme as it is being built: how many weeks, which week is open, what
/// is on each day of it, and whether it is being saved.
class ProgramDraftState {
  const ProgramDraftState({
    this.days = const {},
    this.sessions = const [],
    this.weeks = 4,
    this.week = 1,
    this.saving = false,
  });

  /// Every filled day, keyed `week-dayOfWeek`.
  final Map<String, ProgramDay> days;

  /// The coach's sessions, for the day sheet.
  final List<CoachSession> sessions;

  final int weeks;
  final int week;
  final bool saving;

  ProgramDraftState copyWith({
    Map<String, ProgramDay>? days,
    List<CoachSession>? sessions,
    int? weeks,
    int? week,
    bool? saving,
  }) =>
      ProgramDraftState(
        days: days ?? this.days,
        sessions: sessions ?? this.sessions,
        weeks: weeks ?? this.weeks,
        week: week ?? this.week,
        saving: saving ?? this.saving,
      );
}

/// The programme being edited, without the screen.
///
/// The two text fields and the day sheet stay with the widget; what is here is
/// the shape of the programme and the rule that a week cannot be shorter than
/// the one being looked at.
class ProgramDraftCubit extends Cubit<ProgramDraftState> {
  ProgramDraftCubit({TrainingProgram? program}) : super(_from(program));

  static ProgramDraftState _from(TrainingProgram? program) {
    if (program == null) return const ProgramDraftState();
    return ProgramDraftState(
      days: {
        for (final day in program.days) '${day.weekIndex}-${day.dayOfWeek}': day,
      },
      weeks: program.weeks,
    );
  }

  void setSessions(List<CoachSession> sessions) =>
      emit(state.copyWith(sessions: sessions));

  void openWeek(int week) => emit(state.copyWith(week: week));

  /// A day the coach filled in, or emptied when he chose rest.
  void setDay(int weekday, CoachSession? session) {
    final days = {...state.days};
    final key = '${state.week}-$weekday';
    if (session == null) {
      days.remove(key);
    } else {
      days[key] = ProgramDay(
        weekIndex: state.week,
        dayOfWeek: weekday,
        label: session.title,
        workoutId: session.id,
        workoutTitle: session.title,
      );
    }
    emit(state.copyWith(days: days));
  }

  ProgramDay day(int week, int weekday) =>
      state.days['$week-$weekday'] ?? ProgramDay(weekIndex: week, dayOfWeek: weekday);

  void moreWeeks() {
    if (state.weeks >= 52) return;
    emit(state.copyWith(weeks: state.weeks + 1));
  }

  /// Fewer weeks never leaves the open week past the last one.
  void fewerWeeks() {
    if (state.weeks <= 1) return;
    final weeks = state.weeks - 1;
    emit(state.copyWith(weeks: weeks, week: state.week > weeks ? weeks : state.week));
  }

  void saving(bool saving) => emit(state.copyWith(saving: saving));
}
