import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/datasources/api_workout_detail_source.dart';

/// One assigned session, as one immutable value.
class WorkoutDetailState {
  const WorkoutDetailState({this.detail, this.busy = false, this.failure});

  const WorkoutDetailState.initial() : this();

  final WorkoutDetail? detail;
  final bool busy;
  final Object? failure;
}

/// Reads the session the server holds for one assignment.
class WorkoutDetailCubit extends Cubit<WorkoutDetailState> {
  WorkoutDetailCubit(this._source, this.assignmentId)
      : super(const WorkoutDetailState.initial());

  final ApiWorkoutDetailSource? _source;
  final String assignmentId;

  bool get isDemo => _source == null;

  Future<void> load() async {
    final source = _source;
    if (source == null) return;
    emit(WorkoutDetailState(detail: state.detail, busy: true));
    try {
      emit(WorkoutDetailState(detail: await source.load(assignmentId)));
    } catch (e) {
      emit(WorkoutDetailState(detail: state.detail, failure: e));
    }
  }
}
