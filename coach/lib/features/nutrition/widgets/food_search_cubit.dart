import 'package:flutter_bloc/flutter_bloc.dart';

import '../food_category.dart';
import '../nutrition_plan.dart';

/// The catalogue's half of the food search: one call, one answer.
abstract interface class FoodSearchSource {
  Future<List<FoodRow>> searchFoods(String query);
}

/// What the sheet is showing: the shelf picked, the rows under it, and whether
/// the last ask is still in the air.
class FoodSearchState {
  const FoodSearchState({
    this.rows = const [],
    this.loading = true,
    this.error,
    this.shelf = 'all',
  });

  final List<FoodRow> rows;
  final bool loading;
  final String? error;
  final String shelf;

  FoodSearchState copyWith({
    List<FoodRow>? rows,
    bool? loading,
    String? error,
    bool clearError = false,
    String? shelf,
  }) =>
      FoodSearchState(
        rows: rows ?? this.rows,
        loading: loading ?? this.loading,
        error: clearError ? null : (error ?? this.error),
        shelf: shelf ?? this.shelf,
      );
}

/// Searching the food catalogue from a shelf, or from what the coach typed.
///
/// A shelf with nothing typed asks the server for that shelf's own word, then
/// holds the answer to the shelf: the rows on screen are the shelf, not the
/// first page of the whole catalogue filtered down to two.
class FoodSearchCubit extends Cubit<FoodSearchState> {
  FoodSearchCubit({required this.source}) : super(const FoodSearchState());

  final FoodSearchSource source;

  /// The last ask wins: a slower answer to an older query must not land on top
  /// of a newer one.
  int _ask = 0;

  Future<void> search(String query, {required String failedMessage}) async {
    final mine = ++_ask;
    emit(state.copyWith(loading: true, clearError: true));
    try {
      final shelf = FoodCategory.byId(state.shelf);
      final typed = query.trim();
      final ask = typed.isEmpty && shelf.seed.isNotEmpty ? shelf.seed : typed;
      final rows = await source.searchFoods(ask);
      if (isClosed || mine != _ask) return;
      emit(state.copyWith(rows: _keepTo(rows), loading: false, clearError: true));
    } catch (_) {
      if (isClosed || mine != _ask) return;
      // His words, not the exception's: a stack trace on screen is not a
      // message, and the retry beside it is the action that fixes it.
      emit(state.copyWith(error: failedMessage, loading: false));
    }
  }

  Future<void> selectShelf(String id, String query, {required String failedMessage}) {
    emit(state.copyWith(shelf: id));
    return search(query, failedMessage: failedMessage);
  }

  List<FoodRow> _keepTo(List<FoodRow> rows) => state.shelf == 'all'
      ? rows
      : rows
          .where((row) => FoodCategory.shelfOf(row.name) == state.shelf)
          .toList(growable: false);
}
