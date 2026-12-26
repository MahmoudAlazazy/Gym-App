import 'dart:typed_data';

import 'package:fit_club_coach/features/meals/data/meals_repository.dart';
import 'package:fit_club_coach/features/meals/domain/coach_meal.dart';
import 'package:fit_club_coach/features/meals/presentation/meals_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

/// A library that pages, with the pages a test decides.
class _Paged implements MealsRepository, PagedMealsRepository {
  _Paged(this.pages);

  final List<MealsPage> pages;
  final List<int> asked = [];

  @override
  Future<List<CoachMeal>> loadMeals({String query = ''}) async => pages.first.items;

  @override
  Future<MealsPage> loadMealsPage({String query = '', int page = 1, int limit = 50}) async {
    asked.add(page);
    if (page - 1 >= pages.length) return const MealsPage(items: []);
    return pages[page - 1];
  }

  @override
  Future<List<CatalogueFood>> searchCatalogue(String query) async => const [];

  @override
  Future<String> saveMeal(CoachMealDraft draft) async => 'x';

  @override
  Future<void> deleteMeal(String id) async {}

  @override
  Future<String> uploadPhoto({required Uint8List bytes, required String extension}) async => 'x';

  @override
  Future<String?> photoUrl(String path) async => null;
}

CoachMeal _meal(String id) => CoachMeal(id: id, nameEn: id, kcal: 100);

void main() {
  test('the library opens on one page and asks for the next by number', () async {
    final repo = _Paged([
      MealsPage(items: [_meal('a')], hasMore: true),
      MealsPage(items: [_meal('b')]),
    ]);
    final cubit = MealsCubit(repo);
    await cubit.load();
    expect(cubit.state.meals.map((m) => m.id), ['a']);
    expect(cubit.state.hasMore, isTrue);
    await cubit.loadMore();
    expect(cubit.state.meals.map((m) => m.id), ['a', 'b']);
    expect(cubit.state.hasMore, isFalse);
    expect(repo.asked, [1, 2]);
    await cubit.close();
  });

  test('nothing is asked for once the last page has been read', () async {
    final repo = _Paged([MealsPage(items: [_meal('a')])]);
    final cubit = MealsCubit(repo);
    await cubit.load();
    await cubit.loadMore();
    expect(repo.asked, [1]);
    await cubit.close();
  });
}
