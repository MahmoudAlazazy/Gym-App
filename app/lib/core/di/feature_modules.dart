import '../../features/auth/di/auth_module.dart';
import '../../features/chat/di/chat_module.dart';
import '../../features/home/di/home_module.dart';
import '../../features/home/di/water_module.dart';
import '../../features/nutrition/di/nutrition_module.dart';
import '../../features/plan/di/plan_module.dart';
import '../../features/profile/di/profile_module.dart';
import '../../features/workouts/di/workouts_module.dart';

/// Every feature's registrations, in one place.
///
/// The app calls this once at startup; a test that builds the real router calls
/// the same function, so a route that asks the container finds what the app
/// would have put there. Registering is idempotent: a second call replaces what
/// is there instead of adding a duplicate.
void registerFeatureModules() {
  registerAuthModule(authContainer);
  registerChatModule(chatContainer);
  registerHomeModule(homeContainer);
  registerProfileModule(profileContainer);
  registerPlanModule(planContainer);
  registerWorkoutsModule(workoutsContainer);
  registerNutritionModule(nutritionContainer);
  registerWaterModule(waterContainer);
}
