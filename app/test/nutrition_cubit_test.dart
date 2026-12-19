import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/network/api_client.dart';
import 'package:gym_app/core/network/token_store.dart';
import 'package:gym_app/features/nutrition/data/api_nutrition_repository.dart';
import 'package:gym_app/features/nutrition/domain/nutrition_plan.dart';
import 'package:gym_app/features/nutrition/presentation/nutrition_cubit.dart';
import 'package:gym_app/features/nutrition/presentation/nutrition_plan_screen.dart';

/// The plan as the server sends it, with no network behind it.
class _FakePlan extends ApiNutritionRepository {
  _FakePlan(this.plan_)
      : super(ApiClient(tokenStore: InMemoryTokenStore(), baseUrl: 'http://test.invalid'));

  NutritionPlan plan_;
  final List<String> eaten = [];
  bool fails = false;

  @override
  Future<NutritionPlan?> plan() async {
    if (fails) throw StateError('offline');
    return plan_;
  }

  @override
  Future<void> setEaten(String mealId, {required bool eaten}) async {
    this.eaten.add('$mealId:$eaten');
    plan_ = NutritionPlan(
      id: plan_.id,
      title: plan_.title,
      note: plan_.note,
      meals: [
        for (final meal in plan_.meals)
          if (meal.id == mealId)
            PlanMeal(
              id: meal.id,
              name: meal.name,
              note: meal.note,
              eatenToday: eaten,
              kcal: meal.kcal,
              protein: meal.protein,
              carbs: meal.carbs,
              fat: meal.fat,
              foods: meal.foods,
            )
          else
            meal,
      ],
      kcal: plan_.kcal,
      protein: plan_.protein,
      carbs: plan_.carbs,
      fat: plan_.fat,
    );
  }
}

NutritionPlan _plan() => const NutritionPlan(
      id: 'plan-1',
      title: 'Cut',
      note: '',
      meals: [
        PlanMeal(
          id: 'meal-1',
          name: 'Breakfast',
          note: '',
          eatenToday: false,
          kcal: 420,
          protein: 30,
          carbs: 40,
          fat: 12,
          foods: [],
        ),
      ],
      kcal: 420,
      protein: 30,
      carbs: 40,
      fat: 12,
    );

Widget _screen(NutritionCubit cubit) => MaterialApp(
      home: NutritionPlanScreen(cubit: cubit),
    );

void main() {
  testWidgets('the plan the server sent is what the page draws',
      (tester) async {
    final repo = _FakePlan(_plan());
    final cubit = NutritionCubit(repo);
    await tester.pumpWidget(_screen(cubit));
    await tester.pumpAndSettle();

    expect(find.text('Breakfast'), findsOneWidget);
    expect(cubit.state.plan, isNotNull);
    expect(cubit.state.loading, isFalse);
    expect(cubit.state.failed, isFalse);
  });

  testWidgets('a read that fails says so instead of showing an empty plan',
      (tester) async {
    final repo = _FakePlan(_plan())..fails = true;
    final cubit = NutritionCubit(repo);
    await tester.pumpWidget(_screen(cubit));
    await tester.pumpAndSettle();

    expect(cubit.state.failed, isTrue);
    expect(cubit.state.plan, isNull);
  });

  testWidgets('a tick is written, then the plan is read back',
      (tester) async {
    final repo = _FakePlan(_plan());
    final cubit = NutritionCubit(repo);
    await cubit.load();

    final ok = await cubit.setEaten('meal-1', eaten: true);

    expect(ok, isTrue);
    expect(repo.eaten, ['meal-1:true']);
    expect(cubit.state.plan!.meals.single.eatenToday, isTrue);
    expect(cubit.state.busyMealId, isNull);
  });
}
