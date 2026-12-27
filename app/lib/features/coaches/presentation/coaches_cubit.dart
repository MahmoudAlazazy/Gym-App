import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/entities/coach.dart';
import '../domain/usecases/load_coaches.dart';

/// The directory as one immutable value: the rows the server sent, the query
/// and specialty that produced them, and why they are empty when they are.
class CoachesState {
  const CoachesState({
    this.coaches = const [],
    this.query = '',
    this.specialty,
    this.busy = false,
    this.failure,
  });

  const CoachesState.initial() : this();

  final List<Coach> coaches;
  final String query;
  final String? specialty;
  final bool busy;
  final Object? failure;
}

/// The directory's state. It talks to [LoadCoaches] and nothing else.
class CoachesCubit extends Cubit<CoachesState> {
  CoachesCubit(this._load) : super(const CoachesState.initial());

  final LoadCoaches? _load;

  /// With no use case there is no backend; the screen keeps its own list and
  /// says nothing was loaded.
  bool get isDemo => _load == null;

  Future<void> load() async {
    final useCase = _load;
    if (useCase == null) return;
    emit(CoachesState(
        coaches: state.coaches,
        query: state.query,
        specialty: state.specialty,
        busy: true));
    try {
      final rows =
          await useCase(query: state.query, specialty: state.specialty);
      emit(CoachesState(
          coaches: rows, query: state.query, specialty: state.specialty));
    } catch (e) {
      emit(CoachesState(
          coaches: state.coaches,
          query: state.query,
          specialty: state.specialty,
          failure: e));
    }
  }

  Future<void> search(String value) {
    emit(CoachesState(
        coaches: state.coaches,
        query: value,
        specialty: state.specialty,
        busy: state.busy,
        failure: state.failure));
    return load();
  }

  Future<void> filter(String? specialty) {
    emit(CoachesState(
        coaches: state.coaches,
        query: state.query,
        specialty: specialty,
        busy: state.busy,
        failure: state.failure));
    return load();
  }
}
