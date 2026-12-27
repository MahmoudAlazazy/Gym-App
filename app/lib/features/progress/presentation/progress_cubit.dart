import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/entities/progress_summary.dart';
import '../domain/usecases/load_progress.dart';

/// What the progress screen is showing: nothing yet, the week, or why it could
/// not be read. Immutable, so a rebuild cannot half-update it.
class ProgressState {
  const ProgressState({this.summary, this.busy = false, this.failure});

  const ProgressState.initial() : this();

  final ProgressSummary? summary;
  final bool busy;
  final Object? failure;

  ProgressState copyWith({
    ProgressSummary? summary,
    bool? busy,
    Object? failure,
    bool clearFailure = false,
  }) =>
      ProgressState(
        summary: summary ?? this.summary,
        busy: busy ?? this.busy,
        failure: clearFailure ? null : (failure ?? this.failure),
      );
}

/// The client's own progress, from the one use case that reads it.
class ProgressCubit extends Cubit<ProgressState> {
  ProgressCubit(this._load) : super(const ProgressState.initial());

  final LoadProgress? _load;

  /// No use case means the build has no backend: the screen shows its demo
  /// summary and nothing is asked of the server.
  bool get isDemo => _load == null;

  Future<void> load() async {
    final useCase = _load;
    if (useCase == null) return;
    emit(state.copyWith(busy: true, clearFailure: true));
    try {
      emit(ProgressState(summary: await useCase()));
    } catch (e) {
      emit(ProgressState(summary: state.summary, failure: e));
    }
  }
}
