import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/datasources/api_workout_detail_source.dart';

/// One session as the page draws it: the assignment, its exercises and the
/// ticks he has already written.
class WorkoutDetailState {
  const WorkoutDetailState({
    this.detail,
    this.busy = false,
    this.failure,
    this.isDemo = false,
  });

  final WorkoutDetail? detail;
  final bool busy;

  /// The last failure, cleared by the next read.
  final Object? failure;
  final bool isDemo;
}

/// The session page's state, and the one action that fills it. It calls the
/// source and nothing else.
class WorkoutDetailCubit extends Cubit<WorkoutDetailState> {
  WorkoutDetailCubit(this._source, this.assignmentId)
      : super(WorkoutDetailState(isDemo: _source == null));

  final ApiWorkoutDetailSource? _source;
  final String assignmentId;

  WorkoutDetail? get detail => state.detail;
  bool get busy => state.busy;
  Object? get failure => state.failure;
  bool get isDemo => state.isDemo;

  Future<void> load() async {
    final source = _source;
    if (source == null || state.busy) return;
    emit(WorkoutDetailState(
        detail: state.detail, busy: true, isDemo: state.isDemo));
    try {
      final detail = await source.load(assignmentId);
      emit(WorkoutDetailState(detail: detail, isDemo: state.isDemo));
    } catch (error) {
      emit(WorkoutDetailState(
          detail: state.detail, failure: error, isDemo: state.isDemo));
    }
  }
}
