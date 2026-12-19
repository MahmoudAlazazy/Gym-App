// The capture harnesses open the plan the way the app does: through the use
// cases, with the reader wrapped in the repository.
import 'package:gym_app/features/nutrition/data/api_nutrition_repository.dart';
import 'package:gym_app/features/nutrition/domain/repositories/nutrition_repository.dart';
import 'package:gym_app/features/nutrition/domain/usecases/nutrition_usecases.dart';
import 'package:gym_app/features/nutrition/presentation/nutrition_plan_cubit.dart';

NutritionPlanCubit nutritionPlanCubitFor(NutritionRepository? repository) {
  if (repository == null) return NutritionPlanCubit();
  return NutritionPlanCubit(
    loadPlan: LoadNutritionPlan(repository),
    swapItem: SwapNutritionItem(repository),
    swapMeal: SwapNutritionMeal(repository),
    setEaten: SetMealEaten(repository),
  );
}

/// The same, for a harness that holds the reader itself.
NutritionPlanCubit nutritionPlanCubitForReader(ApiNutritionRepository? reader) =>
    nutritionPlanCubitFor(reader);
