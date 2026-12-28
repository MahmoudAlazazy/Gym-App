import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/meals_repository.dart';
import '../domain/coach_meal.dart';

/// The coach's meal library as the screen draws it.
class MealsState {
  const MealsState({
    this.meals = const [],
    this.query = '',
    this.photoUrls = const {},
    this.busy = false,
    this.failure,
    this.hasMore = false,
    this.loadingMore = false,
    this.page = 1,
    this.total,
  });

  final List<CoachMeal> meals;

  /// Whether the library has another page after the ones already read.
  final bool hasMore;
  final bool loadingMore;

  /// How many pages have been read, so the next one is asked for by number.
  final int page;
  final String query;

  /// How many meals the library holds on the server, across every page. Null
  /// until the server has answered once.
  final int? total;

  /// The signed link for each stored photo, so a thumbnail is not re-signed on
  /// every rebuild.
  final Map<String, String?> photoUrls;
  final bool busy;
  final Object? failure;
}

/// The meal library's state: the list, the search, and the photo links.
class MealsCubit extends Cubit<MealsState> {
  MealsCubit(this._repo) : super(const MealsState());

  final MealsRepository _repo;

  /// A load asked for while one was already running: the running one finishes
  /// and this one runs straight after, so the list always ends up matching the
  /// query in the box rather than whichever request answered last.
  bool _pendingReload = false;

  /// Typing is debounced so a word is one request, not one per letter.
  Timer? _debounce;

  List<CoachMeal> get meals => state.meals;
  String get query => state.query;
  bool get busy => state.busy;
  Object? get failure => state.failure;
  bool get hasFailed => state.failure != null;
  int? get total => state.total;
  String? photoUrl(String path) => state.photoUrls[path];

  void search(String value) {
    if (value == state.query) return;
    emit(MealsState(
      meals: state.meals,
      query: value,
      photoUrls: state.photoUrls,
      busy: state.busy,
      failure: state.failure,
      hasMore: state.hasMore,
      page: state.page,
      total: state.total,
    ));
  }

  /// What the search box calls: the query is kept at once, and the library is
  /// asked for it once he stops typing.
  void searchTyped(String value) {
    if (value == state.query) return;
    search(value);
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), load);
  }

  Future<void> load() async {
    if (state.busy) {
      _pendingReload = true;
      return;
    }
    _pendingReload = false;
    emit(MealsState(
      meals: state.meals,
      query: state.query,
      photoUrls: state.photoUrls,
      busy: true,
      total: state.total,
    ));
    try {
      if (_repo is PagedMealsRepository) {
        final page = await (_repo as PagedMealsRepository)
            .loadMealsPage(query: state.query, page: 1, limit: _pageSize);
        emit(MealsState(
          meals: page.items,
          query: state.query,
          photoUrls: await _photos(page.items, state.photoUrls),
          hasMore: page.hasMore,
          page: 1,
          total: page.total,
        ));
      } else {
        final meals = await _repo.loadMeals(query: state.query);
        emit(MealsState(
          meals: meals,
          query: state.query,
          photoUrls: await _photos(meals, state.photoUrls),
          total: meals.length,
        ));
      }
    } catch (error) {
      emit(MealsState(
        meals: state.meals,
        query: state.query,
        photoUrls: state.photoUrls,
        failure: error,
        total: state.total,
      ));
    }
    if (_pendingReload) {
      _pendingReload = false;
      await load();
    }
  }

  Future<void> reload() => load();

  static const int _pageSize = 50;

  /// The next page, added to the end of the library.
  Future<void> loadMore() async {
    if (state.busy || state.loadingMore || !state.hasMore) return;
    if (_repo is! PagedMealsRepository) return;
    final page = state.page + 1;
    emit(MealsState(
      meals: state.meals,
      query: state.query,
      photoUrls: state.photoUrls,
      hasMore: state.hasMore,
      loadingMore: true,
      page: state.page,
      total: state.total,
    ));
    try {
      final next = await (_repo as PagedMealsRepository)
          .loadMealsPage(query: state.query, page: page, limit: _pageSize);
      final seen = {for (final meal in state.meals) meal.id};
      final added = [
        for (final meal in next.items)
          if (!seen.contains(meal.id)) meal,
      ];
      emit(MealsState(
        meals: [...state.meals, ...added],
        query: state.query,
        photoUrls: await _photos(added, state.photoUrls),
        hasMore: next.hasMore,
        page: page,
        total: next.total,
      ));
    } catch (_) {
      // A page that does not arrive keeps the meals he was already reading on
      // screen, and the next scroll asks again; it is not a library that
      // failed to open.
      emit(MealsState(
        meals: state.meals,
        query: state.query,
        photoUrls: state.photoUrls,
        hasMore: state.hasMore,
        page: state.page,
        total: state.total,
      ));
    }
  }

  Future<bool> delete(String id) async {
    if (state.busy) return false;
    emit(MealsState(
      meals: state.meals,
      query: state.query,
      photoUrls: state.photoUrls,
      busy: true,
      total: state.total,
    ));
    try {
      await _repo.deleteMeal(id);
      emit(MealsState(
        meals: state.meals.where((m) => m.id != id).toList(),
        query: state.query,
        photoUrls: state.photoUrls,
        hasMore: state.hasMore,
        page: state.page,
        total: state.total == null ? null : state.total! - 1,
      ));
      return true;
    } catch (error) {
      emit(MealsState(
        meals: state.meals,
        query: state.query,
        photoUrls: state.photoUrls,
        failure: error,
        total: state.total,
      ));
      return false;
    }
  }

  Future<bool> save(CoachMealDraft draft) async {
    if (state.busy) return false;
    emit(MealsState(
      meals: state.meals,
      query: state.query,
      photoUrls: state.photoUrls,
      busy: true,
      total: state.total,
    ));
    try {
      await _repo.saveMeal(draft);
      if (_repo is PagedMealsRepository) {
        final page = await (_repo as PagedMealsRepository)
            .loadMealsPage(query: state.query, page: 1, limit: _pageSize);
        emit(MealsState(
          meals: page.items,
          query: state.query,
          photoUrls: await _photos(page.items, state.photoUrls),
          hasMore: page.hasMore,
          page: 1,
          total: page.total,
        ));
        return true;
      }
      final meals = await _repo.loadMeals(query: state.query);
      emit(MealsState(
        meals: meals,
        query: state.query,
        photoUrls: await _photos(meals, state.photoUrls),
        total: meals.length,
      ));
      return true;
    } catch (error) {
      emit(MealsState(
        meals: state.meals,
        query: state.query,
        photoUrls: state.photoUrls,
        failure: error,
        total: state.total,
      ));
      return false;
    }
  }

  Future<String> uploadPhoto(
          {required Uint8List bytes, required String extension}) =>
      _repo.uploadPhoto(bytes: bytes, extension: extension);

  Future<Map<String, String?>> _photos(
      List<CoachMeal> meals, Map<String, String?> known) async {
    final urls = Map<String, String?>.from(known);
    for (final meal in meals) {
      final path = meal.photoPath;
      if (path == null || path.isEmpty) continue;
      if (urls.containsKey(path)) continue;
      urls[path] = await _repo.photoUrl(path);
    }
    return urls;
  }

  @override
  Future<void> close() {
    _debounce?.cancel();
    return super.close();
  }
}
