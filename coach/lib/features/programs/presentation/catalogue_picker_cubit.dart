import 'package:flutter_bloc/flutter_bloc.dart';

import '../../catalogue/data/catalogue_repository.dart';
import '../../catalogue/domain/catalogue_exercise.dart';

/// The catalogue as the picker shows it: the page it loaded, what is ticked,
/// and whether the last load is still in the air.
class CataloguePickState {
  const CataloguePickState({
    this.items = const [],
    this.loading = true,
    this.error,
    this.selected = const {},
    this.chosen = const {},
  });

  final List<CatalogueExercise> items;
  final bool loading;
  final String? error;

  /// The ids ticked, and the rows themselves so the screen can hand them back
  /// without looking them up again.
  final Set<String> selected;
  final Map<String, CatalogueExercise> chosen;

  CataloguePickState copyWith({
    List<CatalogueExercise>? items,
    bool? loading,
    String? error,
    bool clearError = false,
    Set<String>? selected,
    Map<String, CatalogueExercise>? chosen,
  }) =>
      CataloguePickState(
        items: items ?? this.items,
        loading: loading ?? this.loading,
        error: clearError ? null : (error ?? this.error),
        selected: selected ?? this.selected,
        chosen: chosen ?? this.chosen,
      );
}

class CataloguePickCubit extends Cubit<CataloguePickState> {
  CataloguePickCubit({required this.repository}) : super(const CataloguePickState());

  final CatalogueRepository repository;

  /// The last load wins: a slower answer to an older search must not land on top
  /// of a newer one.
  int _ask = 0;

  Future<void> load(String query, {required String Function(Object) errorText}) async {
    final mine = ++_ask;
    emit(state.copyWith(loading: true, clearError: true));
    try {
      final page = await repository.loadExercises(query: query, limit: 60);
      if (isClosed || mine != _ask) return;
      emit(state.copyWith(items: page.items, loading: false, clearError: true));
    } catch (error) {
      if (isClosed || mine != _ask) return;
      // The catalogue did not load: say that, not what the socket said.
      emit(state.copyWith(loading: false, error: errorText(error)));
    }
  }

  void toggle(CatalogueExercise exercise) {
    final selected = {...state.selected};
    final chosen = {...state.chosen};
    if (selected.contains(exercise.id)) {
      selected.remove(exercise.id);
      chosen.remove(exercise.id);
    } else {
      selected.add(exercise.id);
      chosen[exercise.id] = exercise;
    }
    emit(state.copyWith(selected: selected, chosen: chosen));
  }
}
