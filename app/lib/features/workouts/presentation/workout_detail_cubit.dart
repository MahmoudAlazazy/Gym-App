import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/entities/workout_detail.dart';
import '../domain/usecases/load_workout_detail.dart';

/// One value that means "leave this field as it is", so a copy can clear the
/// nullable fields.
const Object _keep = Object();

/// What the session page draws: the assignment, and whether the read behind it
/// is still running or failed.
class WorkoutDetailState {
  const WorkoutDetailState({
    this.detail,
    this.busy = false,
    this.failure,
    this.isDemo = false,
  });

  final WorkoutDetail? detail;

  /// True while the read runs, so a second tap cannot ask twice.
  final bool busy;

  /// The last failure, cleared by the next read.
  final Object? failure;

  final bool isDemo;

  WorkoutDetailState copyWith({
    Object? detail = _keep,
    bool? busy,
    Object? failure = _keep,
    bool? isDemo,
  }) =>
      WorkoutDetailState(
        detail:
            identical(detail, _keep) ? this.detail : detail as WorkoutDetail?,
        busy: busy ?? this.busy,
        failure: identical(failure, _keep) ? this.failure : failure,
        isDemo: isDemo ?? this.isDemo,
      );

  @override
  bool operator ==(Object other) =>
      other is WorkoutDetailState &&
      identical(other.detail, detail) &&
      other.busy == busy &&
      other.failure == failure &&
      other.isDemo == isDemo;

  @override
  int get hashCode => Object.hash(detail, busy, failure, isDemo);
}

/// The session page's state, and the one action that fills it. It calls the use
/// case and nothing else, and keeps nothing outside the state it emits.
class WorkoutDetailCubit extends Cubit<WorkoutDetailState> {
  WorkoutDetailCubit(this._load, this.assignmentId)
      : super(WorkoutDetailState(isDemo: _load == null));

  final LoadWorkoutDetail? _load;
  final String assignmentId;

  WorkoutDetail? get detail => state.detail;
  bool get busy => state.busy;
  Object? get failure => state.failure;
  bool get isDemo => state.isDemo;

  /// One read per visit. A second call while the first is running is ignored,
  /// and a failed read keeps the session that is already on screen.
  Future<void> load() async {
    final useCase = _load;
    if (useCase == null || state.busy) return;
    emit(state.copyWith(busy: true, failure: null));
    final result = await useCase(assignmentId);
    if (isClosed) return;
    result.fold(
      (detail) => emit(state.copyWith(detail: detail, busy: false)),
      (error) => emit(state.copyWith(failure: error, busy: false)),
    );
  }
}
