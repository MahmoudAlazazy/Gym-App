import 'package:fit_club_coach/features/nutrition/nutrition_plan.dart';
import 'package:fit_club_coach/features/nutrition/widgets/food_search_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

class _Source implements FoodSearchSource {
  _Source({this.rows = const [], this.fails = false});

  final List<FoodRow> rows;
  final bool fails;
  final List<String> asked = [];

  @override
  Future<List<FoodRow>> searchFoods(String query) async {
    asked.add(query);
    if (fails) throw StateError('offline');
    return rows;
  }
}

void main() {
  test('opens on everything, loading', () async {
    final cubit = FoodSearchCubit(source: _Source());
    expect(cubit.state.shelf, 'all');
    expect(cubit.state.loading, isTrue);
    expect(cubit.state.rows, isEmpty);
    await cubit.close();
  });

  test('what he typed is what is asked for', () async {
    final source = _Source(rows: const [FoodRow(id: '1', name: 'Rice', kcal: 130)]);
    final cubit = FoodSearchCubit(source: source);
    await cubit.search('  rice ', failedMessage: 'no');
    expect(source.asked, ['rice']);
    expect(cubit.state.rows.single.name, 'Rice');
    expect(cubit.state.loading, isFalse);
    await cubit.close();
  });

  test('a search that failed says it in the screen words', () async {
    final cubit = FoodSearchCubit(source: _Source(fails: true));
    await cubit.search('rice', failedMessage: 'the catalogue did not load');
    expect(cubit.state.error, 'the catalogue did not load');
    expect(cubit.state.loading, isFalse);
    await cubit.close();
  });

  test('the pool opens on everything and asks for each shelf once', () async {
    final source = _Source(rows: const [
      FoodRow(id: '2', name: 'Chicken breast', kcal: 165),
      FoodRow(id: '1', name: 'Rice', kcal: 130),
    ]);
    final cubit = FoodSearchCubit(source: source);
    await cubit.loadPool(failedMessage: 'no');
    // One page of everything, then one page per shelf: the pool is filled
    // before the coach touches a chip.
    expect(source.asked.first, '');
    expect(source.asked.length, greaterThan(1));
    expect(cubit.state.rows.length, 2);
    await cubit.close();
  });

  test('a shelf narrows what the sheet holds, and asks for nothing', () async {
    final source = _Source(rows: const [
      FoodRow(id: '2', name: 'Chicken breast', kcal: 165),
      FoodRow(id: '1', name: 'Rice', kcal: 130),
    ]);
    final cubit = FoodSearchCubit(source: source);
    await cubit.loadPool(failedMessage: 'no');
    final asked = source.asked.length;
    cubit.selectShelf('chicken');
    expect(source.asked.length, asked);
    expect(cubit.state.shelf, 'chicken');
    expect(cubit.state.rows.map((row) => row.name), ['Chicken breast']);
    // "All" gives the whole pool back.
    cubit.selectShelf('all');
    expect(cubit.state.rows.length, 2);
    await cubit.close();
  });
}
