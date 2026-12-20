import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/entities/goal_profile.dart';
import '../domain/usecases/goal_usecases.dart';

/// The questionnaire as one immutable value: what has been answered so far,
/// when it was completed, and why a save failed when it did.
class GoalProfileState {
  const GoalProfileState({
    this.answers = const GoalAnswers(),
    this.completedAt,
    this.busy = false,
    this.failure,
  });

  const GoalProfileState.initial() : this();

  final GoalAnswers answers;
  final DateTime? completedAt;
  final bool busy;
  final Object? failure;

  bool get isComplete => completedAt != null;
}

/// The questionnaire's state: the answers so far, and the save for each step.
class GoalProfileCubit extends Cubit<GoalProfileState> {
  GoalProfileCubit({LoadGoalProfile? load, SaveGoalAnswers? save, GoalAnswers? initial})
      : _load = load,
        _save = save,
        super(GoalProfileState(answers: initial ?? const GoalAnswers()));

  final LoadGoalProfile? _load;
  final SaveGoalAnswers? _save;

  /// With no use cases nothing is written while the steps run. On the
  /// registration journey that is on purpose: the answers stay in memory until
  /// the last step creates the account, and then they are saved in one go. The
  /// steps still merge and still count as answered.
  bool get isDemo => _save == null;

  Future<void> restore() async {
    final useCase = _load;
    if (useCase == null) return;
    emit(GoalProfileState(
        answers: state.answers, completedAt: state.completedAt, busy: true));
    try {
      final profile = await useCase();
      emit(GoalProfileState(
        answers: profile?.answers ?? state.answers,
        completedAt: profile?.completedAt ?? state.completedAt,
      ));
    } catch (e) {
      emit(GoalProfileState(
          answers: state.answers, completedAt: state.completedAt, failure: e));
    }
  }

  /// Saves one step. The answers are merged locally too, so the next step shows
  /// what the person picked even before the row comes back.
  Future<bool> saveStep(GoalAnswers step) async {
    final merged = state.answers.merge(step);
    final useCase = _save;
    if (useCase == null) {
      emit(GoalProfileState(
          answers: merged, completedAt: state.completedAt));
      return true;
    }
    emit(GoalProfileState(
        answers: state.answers, completedAt: state.completedAt, busy: true));
    try {
      final saved = await useCase(merged);
      emit(GoalProfileState(
          answers: saved.answers, completedAt: saved.completedAt));
      return true;
    } catch (e) {
      emit(GoalProfileState(
          answers: merged, completedAt: state.completedAt, failure: e));
      return false;
    }
  }
}
