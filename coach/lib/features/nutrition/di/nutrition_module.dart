import 'package:get_it/get_it.dart';

import '../../../core/network/api_client.dart';
import '../api_nutrition_repository.dart';

/// The nutrition feature's own registrations.
///
/// The plan is API-only: a build on the demo wiring has no client, so nothing is
/// registered and the screen keeps opening with an empty plan instead of
/// crashing.
void registerNutritionModule(GetIt getIt, {ApiClient? api}) {
  if (getIt.isRegistered<ApiNutritionRepository>()) {
    getIt.unregister<ApiNutritionRepository>();
  }
  if (api == null) return;
  getIt.registerFactory<ApiNutritionRepository>(() => ApiNutritionRepository(api));
}

/// The plan repository when this build has an API client, null when it does not.
ApiNutritionRepository? nutritionRepositoryOrNull() =>
    nutritionContainer.isRegistered<ApiNutritionRepository>()
        ? nutritionContainer<ApiNutritionRepository>()
        : null;

/// The nutrition feature's own container: its own instance, not the global one.
final GetIt nutritionContainer = GetIt.asNewInstance();
