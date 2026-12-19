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
  final bool busy;

  /// The last failure, cleared by the next read.
  final Object? failure;
  final bool isDemo;
}

/// The home screen's state, and the one action that fills it. It calls the use
/// case and nothing else.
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
    emit(HomeState(
        overview: state.overview, busy: true, isDemo: state.isDemo));
    try {
      final overview = await useCase(today: _clock());
      emit(HomeState(overview: overview, isDemo: state.isDemo));
    } catch (error) {
      emit(HomeState(
          overview: state.overview, failure: error, isDemo: state.isDemo));
    }
  }
}
