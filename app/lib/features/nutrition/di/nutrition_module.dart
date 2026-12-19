import 'package:get_it/get_it.dart';

import '../../../core/di/service_locator.dart';
import '../domain/repositories/nutrition_repository.dart';
import '../domain/usecases/nutrition_usecases.dart';
import '../presentation/nutrition_plan_cubit.dart';

/// The nutrition feature's own registrations.
///
/// The reader is the only thing that knows the API; the repository wraps it, the
/// use cases answer with a Result, and the cubit the plan page reads is built
/// here.
void registerNutritionModule(GetIt getIt) {
  final reader = ServiceLocator.nutritionRepository;
  if (reader != null) {
    _put<NutritionRepository>(getIt, reader);
    _put<LoadNutritionPlan>(
        getIt, LoadNutritionPlan(getIt<NutritionRepository>()));
    _put<SwapNutritionItem>(
        getIt, SwapNutritionItem(getIt<NutritionRepository>()));
    _put<SwapNutritionMeal>(
        getIt, SwapNutritionMeal(getIt<NutritionRepository>()));
    _put<SetMealEaten>(getIt, SetMealEaten(getIt<NutritionRepository>()));
  }

  if (getIt.isRegistered<NutritionPlanCubit>()) {
    getIt.unregister<NutritionPlanCubit>();
  }
  getIt.registerFactory<NutritionPlanCubit>(
    () => NutritionPlanCubit(
      loadPlan: _of<LoadNutritionPlan>(getIt),
      swapItem: _of<SwapNutritionItem>(getIt),
      swapMeal: _of<SwapNutritionMeal>(getIt),
      setEaten: _of<SetMealEaten>(getIt),
    ),
  );
}

/// The nutrition feature's one container.
final GetIt nutritionContainer = GetIt.instance;

void _put<T extends Object>(GetIt getIt, T? value) {
  if (value == null) return;
  if (getIt.isRegistered<T>()) getIt.unregister<T>();
  getIt.registerSingleton<T>(value);
}

T? _of<T extends Object>(GetIt getIt) =>
    getIt.isRegistered<T>() ? getIt<T>() : null;
