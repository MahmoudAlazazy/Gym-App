import 'dart:async';
import 'dart:typed_data';

import 'package:fit_club_coach/features/meals/data/meals_repository.dart';
import 'package:fit_club_coach/features/meals/domain/coach_meal.dart';
import 'package:fit_club_coach/features/meals/presentation/meals_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

/// A library that answers by query, so a test can watch which query the list
/// ends up showing.
class _Library implements MealsRepository, PagedMealsRepository {
  _Library({this.failMore = false});

  final bool failMore;
  final List<String> asked = [];
  Completer<void>? hold;
  int total = 0;

  @override
  Future<MealsPage> loadMealsPage(
      {String query = '', int page = 1, int limit = 50}) async {
    asked.add('$query#$page');
    if (page > 1 && failMore) throw StateError('the next page did not arrive');
    if (hold != null) await hold!.future;
    return MealsPage(
      items: [
        CoachMeal(
            id: '${query.isEmpty ? 'all' : query}-$page',
            nameEn: query,
            kcal: 100)
      ],
      hasMore: page == 1,
      total: total,
    );
  }

  @override
  Future<List<CoachMeal>> loadMeals({String query = ''}) async =>
      (await loadMealsPage(query: query)).items;

  @override
  Future<List<CatalogueFood>> searchCatalogue(String query) async => const [];

  @override
  Future<String> saveMeal(CoachMealDraft draft) async => 'x';

  @override
  Future<void> deleteMeal(String id) async {}

  @override
  Future<String> uploadPhoto(
          {required Uint8List bytes, required String extension}) async =>
      'x';

  @override
  Future<String?> photoUrl(String path) async => null;
}

void main() {
  test('a word typed quickly is one request, for the whole word', () async {
    final repo = _Library();
    final cubit = MealsCubit(repo);
    cubit.searchTyped('c');
    cubit.searchTyped('ch');
    cubit.searchTyped('chi');
    await Future<void>.delayed(const Duration(milliseconds: 400));
    await cubit.close();
    expect(repo.asked, ['chi#1']);
    expect(cubit.state.query, 'chi');
  });

  test('a query typed during a load still wins', () async {
    final repo = _Library();
    final cubit = MealsCubit(repo);
    repo.hold = Completer<void>();
    final first = cubit.load();
    cubit.searchTyped('oats');
    // The debounce fires while the first page is still in flight.
    await Future<void>.delayed(const Duration(milliseconds: 350));
    repo.hold!.complete();
    await first;
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(cubit.state.query, 'oats');
    expect(cubit.state.meals.map((m) => m.nameEn), ['oats']);
    await cubit.close();
  });

  test('a page that fails keeps the meals already on screen', () async {
    final repo = _Library(failMore: true);
    final cubit = MealsCubit(repo);
    await cubit.load();
    expect(cubit.state.meals, isNotEmpty);
    await cubit.loadMore();
    expect(cubit.state.meals, isNotEmpty);
    expect(cubit.state.failure, isNull);
    expect(cubit.state.loadingMore, isFalse);
    await cubit.close();
  });

  test('the count is the library size the server reports', () async {
    final repo = _Library()..total = 137;
    final cubit = MealsCubit(repo);
    await cubit.load();
    expect(cubit.total, 137);
    expect(cubit.meals.length, 1);
    await cubit.close();
  });
}
