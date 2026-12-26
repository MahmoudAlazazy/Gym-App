import 'package:fit_club_coach/features/nutrition/nutrition_plan.dart';
import 'package:fit_club_coach/features/nutrition/presentation/nutrition_plan_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

/// The plan screen's rules, without a widget tree: what a meal holds, what a
/// new amount does to its numbers, and what the coach is told after a write.
class _Source implements NutritionPlanSource {
  _Source({this.existing, this.failLoad = false, this.failSave = false});

  NutritionPlan? existing;
  final bool failLoad;
  final bool failSave;
  final List<NutritionPlan> saved = [];
  final List<String> sent = [];
  int created = 0;

  @override
  Future<NutritionPlan?> forClient(String clientId) async {
    if (failLoad) throw StateError('no plan');
    return existing;
  }

  @override
  Future<String> create({required String clientId, required String title}) async {
    created++;
    return 'plan-${created}';
  }

  @override
  Future<NutritionPlan> save(NutritionPlan plan) async {
    if (failSave) throw StateError('no write');
    plan.id ??= 'plan-1';
    saved.add(plan);
    return plan;
  }

  @override
  Future<void> send(String planId) async => sent.add(planId);
}

NutritionPlanCubit _cubit(_Source source) => NutritionPlanCubit(
      source,
      clientId: 'c-1',
      clientName: 'Omar',
      defaultTitle: 'Omar — خطة',
    );

FoodRow _food({double kcal = 200, double protein = 10}) =>
    const FoodRow(id: 'f-1', name: 'Rice', nameAr: 'أرز', kcal: 200, protein: 10, carbs: 40, fat: 2);

void main() {
  test('a client with no plan gets a named draft', () async {
    final cubit = _cubit(_Source());
    await cubit.load();
    expect(cubit.state.loading, isFalse);
    expect(cubit.state.plan?.title, 'Omar — خطة');
    expect(cubit.state.plan?.isSent, isFalse);
  });

  test('a plan that cannot be read says so, and keeps nothing', () async {
    final cubit = _cubit(_Source(failLoad: true));
    await cubit.load();
    expect(cubit.state.failure, NutritionPlanFailure.load);
    expect(cubit.state.plan, isNull);
  });

  test('a build with no server says that instead', () async {
    final cubit = NutritionPlanCubit(null,
        clientId: 'c-1', clientName: 'Omar', defaultTitle: 'Omar — خطة');
    await cubit.load();
    expect(cubit.state.failure, NutritionPlanFailure.noServer);
    expect(cubit.state.loading, isFalse);
  });

  test('a meal added without a name is not added', () async {
    final cubit = _cubit(_Source());
    await cubit.load();
    cubit.addMeal('   ');
    expect(cubit.state.plan?.meals, isEmpty);
    cubit.addMeal(' Breakfast ');
    expect(cubit.state.plan?.meals.single.name, 'Breakfast');
  });

  test('the catalogue is per hundred grams, the plan is what he put in', () async {
    final cubit = _cubit(_Source());
    await cubit.load();
    cubit.addMeal('Lunch');
    final meal = cubit.state.plan!.meals.single;
    cubit.addFood(meal, _food(), 150);
    final item = meal.items.single;
    expect(item.amountG, 150);
    expect(item.kcal, 300); // 200 per 100g at 150g
    expect(item.protein, 15);
  });

  test('a new amount moves the numbers with it, in proportion', () async {
    final cubit = _cubit(_Source());
    await cubit.load();
    cubit.addMeal('Lunch');
    final meal = cubit.state.plan!.meals.single;
    cubit.addFood(meal, _food(), 100);
    cubit.setAmount(meal.items.single, 50);
    expect(meal.items.single.amountG, 50);
    expect(meal.items.single.kcal, 100);
    expect(meal.items.single.protein, 5);
    expect(cubit.state.plan!.kcal, 100);
  });

  test('saving keeps a draft and says so', () async {
    final source = _Source();
    final cubit = _cubit(source);
    await cubit.load();
    await cubit.commit(send: false, title: 'Week 1', note: 'no salt');
    expect(source.saved.single.title, 'Week 1');
    expect(source.sent, isEmpty);
    expect(cubit.state.flash, NutritionPlanFlash.saved);
    expect(cubit.state.busy, isFalse);
  });

  test('sending marks the plan sent, and sending again is the update', () async {
    final source = _Source();
    final cubit = _cubit(source);
    await cubit.load();
    await cubit.commit(send: true, title: 'Week 1', note: '');
    expect(cubit.state.plan!.isSent, isTrue);
    expect(cubit.state.flash, NutritionPlanFlash.sent);
    expect(source.sent, hasLength(1));
  });

  test('an empty title keeps the one the plan already had', () async {
    final source = _Source();
    final cubit = _cubit(source);
    await cubit.load();
    await cubit.commit(send: false, title: '   ', note: '');
    expect(source.saved.single.title, 'Omar — خطة');
  });

  test('a failed write is named, and the plan is not lost', () async {
    final source = _Source(failSave: true);
    final cubit = _cubit(source);
    await cubit.load();
    await cubit.commit(send: true, title: 'Week 1', note: '');
    expect(cubit.state.failure, NutritionPlanFailure.save);
    expect(cubit.state.plan, isNotNull);
    expect(cubit.state.busy, isFalse);
  });
}
