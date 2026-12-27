import 'package:flutter_bloc/flutter_bloc.dart';

import '../food_category.dart';
import '../nutrition_plan.dart';

/// The catalogue's half of the food search: one call, one answer.
abstract interface class FoodSearchSource {
  Future<List<FoodRow>> searchFoods(String query);
}

/// What the sheet is showing: the shelf picked, the rows under it, everything
/// the sheet holds, and whether a read is still in the air.
class FoodSearchState {
  const FoodSearchState({
    this.rows = const [],
    this.pool = const [],
    this.loading = true,
    this.error,
    this.shelf = 'all',
  });

  final List<FoodRow> rows;

  /// Every row the sheet holds: the catalogue's own first page plus one page
  /// per shelf, read once when the sheet opens. A shelf narrows this on the
  /// phone, so picking one asks the server nothing.
  final List<FoodRow> pool;

  final bool loading;
  final String? error;
  final String shelf;

  FoodSearchState copyWith({
    List<FoodRow>? rows,
    List<FoodRow>? pool,
    bool? loading,
    String? error,
    bool clearError = false,
    String? shelf,
  }) =>
      FoodSearchState(
        rows: rows ?? this.rows,
        pool: pool ?? this.pool,
        loading: loading ?? this.loading,
        error: clearError ? null : (error ?? this.error),
        shelf: shelf ?? this.shelf,
      );
}

/// Searching the food catalogue from a shelf, or from what the coach typed.
///
/// The catalogue is thousands of rows and the API hands out a page at a time, so
/// the sheet opens by reading its own first page and one page for each shelf.
/// A shelf then narrows that pool on the phone: the chips are instant and cost
/// nothing. Only typing asks the server again.
class FoodSearchCubit extends Cubit<FoodSearchState> {
  FoodSearchCubit({required this.source}) : super(const FoodSearchState());

  final FoodSearchSource source;

  /// The last ask wins: a slower answer to an older query must not land on top
  /// of a newer one.
  int _ask = 0;

  /// Fills the pool, then shows it: what the sheet opens on.
  Future<void> loadPool({required String failedMessage}) async {
    final mine = ++_ask;
    emit(state.copyWith(loading: true, clearError: true));
    final answers = await Future.wait<List<FoodRow>>([
      for (final query in ['', ...FoodCategory.shelves.map((s) => s.seed)])
        if (query.isEmpty)
          source.searchFoods('').catchError((Object _) => const <FoodRow>[])
        else
          source.searchFoods(query).catchError((Object _) => const <FoodRow>[]),
    ]);
    if (isClosed || mine != _ask) return;
    final seen = <String>{};
    final loaded = <FoodRow>[
      for (final rows in answers)
        for (final row in rows)
          if (seen.add(row.id)) row,
    ]..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    emit(state.copyWith(
      pool: loaded,
      rows: _keepTo(loaded),
      loading: false,
      clearError: true,
      error: loaded.isEmpty ? failedMessage : null,
    ));
  }

  /// A shelf, or "all": pure filtering of what the sheet already holds.
  void selectShelf(String id) => emit(state.copyWith(
        shelf: id,
        rows: _ofShelf(state.pool, id),
        clearError: true,
      ));

  Future<void> search(String query, {required String failedMessage}) async {
    final mine = ++_ask;
    emit(state.copyWith(loading: true, clearError: true));
    try {
      final rows = await source.searchFoods(query.trim());
      if (isClosed || mine != _ask) return;
      emit(state.copyWith(rows: _keepTo(rows), loading: false, clearError: true));
    } catch (_) {
      if (isClosed || mine != _ask) return;
      // His words, not the exception's: a stack trace on screen is not a
      // message, and the retry beside it is the action that fixes it.
      emit(state.copyWith(error: failedMessage, loading: false));
    }
  }

  List<FoodRow> _keepTo(List<FoodRow> rows) => _ofShelf(rows, state.shelf);

  static List<FoodRow> _ofShelf(List<FoodRow> rows, String shelf) => shelf == 'all'
      ? rows
      : rows
          .where((row) => FoodCategory.shelfOf(row.name, nameAr: row.nameAr) == shelf)
          .toList(growable: false);
}
