import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/entities/home_overview.dart';
import '../domain/usecases/load_home_overview.dart';

/// The dashboard as one immutable value: what the server sent, whether the read
/// is still running, and why it is not there when it is not.
class HomeState {
  const HomeState({this.overview, this.busy = false, this.failure});

  const HomeState.initial() : this();

  final HomeOverview? overview;
  final bool busy;
  final Object? failure;

  HomeState copyWith({
    HomeOverview? overview,
    bool? busy,
    Object? failure,
    bool clearFailure = false,
  }) =>
      HomeState(
        overview: overview ?? this.overview,
        busy: busy ?? this.busy,
        failure: clearFailure ? null : (failure ?? this.failure),
      );
}

/// The home screen's state. With no use case it reports demo and the screen
/// keeps its own fixtures.
class HomeCubit extends Cubit<HomeState> {
  HomeCubit(this._load, {DateTime Function()? clock})
      : _clock = clock ?? DateTime.now,
        super(const HomeState.initial());

  final LoadHomeOverview? _load;
  final DateTime Function() _clock;

  bool get isDemo => _load == null;

  Future<void> load() async {
    final useCase = _load;
    if (useCase == null) return;
    emit(state.copyWith(busy: true, clearFailure: true));
    try {
      emit(HomeState(overview: await useCase(today: _clock())));
    } catch (e) {
      emit(HomeState(overview: state.overview, failure: e));
    }
  }
}
