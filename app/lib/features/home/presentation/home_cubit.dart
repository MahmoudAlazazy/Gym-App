import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/entities/home_overview.dart';
import '../domain/usecases/load_home_overview.dart';

/// What the home screen draws: the client's day, and whether the read behind it
/// is still running or failed. With no use case there is no backend, and the
/// screen keeps its own fixtures rather than show numbers nobody owns.
class HomeState {
  const HomeState({
    this.overview,
    this.busy = false,
    this.failure,
    this.isDemo = false,
  });

  final HomeOverview? overview;

  /// True while the read runs. A second tap while it is set is ignored, so the
  /// tab can never ask twice for the same day.
  final bool busy;

  /// The last failure, cleared by the next read.
  final Object? failure;

  final bool isDemo;

  HomeState copyWith({
    HomeOverview? overview,
    bool? busy,
    Object? failure = _keep,
    bool? isDemo,
  }) =>
      HomeState(
        overview: overview ?? this.overview,
        busy: busy ?? this.busy,
        failure: identical(failure, _keep) ? this.failure : failure,
        isDemo: isDemo ?? this.isDemo,
      );

  @override
  bool operator ==(Object other) =>
      other is HomeState &&
      identical(other.overview, overview) &&
      other.busy == busy &&
      other.failure == failure &&
      other.isDemo == isDemo;

  @override
  int get hashCode => Object.hash(overview, busy, failure, isDemo);
}

/// One value that means "leave this field as it is", so a copy can clear the
/// nullable failure.
const Object _keep = Object();

/// The home screen's state, and the one action that fills it. It calls the use
/// case and nothing else, and keeps nothing outside the state it emits.
class HomeCubit extends Cubit<HomeState> {
  HomeCubit(this._load, {DateTime Function()? clock})
      : _clock = clock ?? DateTime.now,
        super(HomeState(isDemo: _load == null));

  final LoadHomeOverview? _load;
  final DateTime Function() _clock;

  HomeOverview? get overview => state.overview;
  bool get busy => state.busy;
  Object? get failure => state.failure;
  bool get isDemo => state.isDemo;

  /// One read per visit. A second call while the first is running is ignored,
  /// so a retry button cannot start two reads.
  Future<void> load() async {
    final useCase = _load;
    if (useCase == null || state.busy) return;
    emit(state.copyWith(busy: true, failure: null));
    try {
      final overview = await useCase(today: _clock());
      if (isClosed) return;
      emit(state.copyWith(overview: overview, busy: false));
    } catch (error) {
      if (isClosed) return;
      // The day that was already on screen stays: a failed read must not empty
      // the tab he is looking at.
      emit(state.copyWith(failure: error, busy: false));
    }
  }
}
