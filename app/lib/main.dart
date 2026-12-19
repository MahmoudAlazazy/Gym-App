import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'core/config/app_config.dart';
import 'core/config/config_error_app.dart';
import 'core/network/api_config.dart';
import 'core/di/service_locator.dart';
import 'core/i18n/locale_controller.dart';
import 'core/session/session_decision_store.dart';
import 'features/auth/di/auth_module.dart';
import 'features/chat/di/chat_module.dart';
import 'core/session/deep_link.dart';
import 'features/workouts/presentation/widgets/muscle_map_body.dart';
import 'features/home/di/home_module.dart';
import 'features/home/di/water_module.dart';
import 'features/nutrition/di/nutrition_module.dart';
import 'features/plan/di/plan_module.dart';
import 'features/workouts/di/workouts_module.dart';
import 'features/profile/di/profile_module.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // A half-filled environment is a configuration mistake, not a mode: say so on
  // screen instead of quietly starting in demo mode.
  final configError = AppConfig.configError;
  if (configError != null) {
    debugPrint('[config] $configError');
    runApp(ConfigErrorApp(message: configError));
    return;
  }

  // The language is read before the first frame: a stored choice always wins,
  // and the first launch decides once from the device and writes it down.
  final locales = LocaleController();
  await locales.load();

  // The muscle map reads its vendored path data before the first frame.
  await MuscleMapBody.preload();

  // A sign-up that was interrupted comes back where it stopped, before the
  // first screen asks the draft anything.
  await ServiceLocator.registrationDraft.restore();

  // The API is where the app lives, and its address has a default, so the app is
  // wired on a plain `flutter run` with no file to create. The Supabase client
  // is only for the few screens that still read the old project.
  if (AppConfig.isBackendConfigured) {
    await Supabase.initialize(
      url: AppConfig.supabaseUrl,
      publishableKey: AppConfig.supabaseAnonKey,
    );
  }
  if (ApiConfig.isConfigured || AppConfig.isBackendConfigured) {
    ServiceLocator.init();
    // The chat feature reads its cubit from the container; registering it here
    // keeps the screen free of the wiring.
    registerChatModule(chatContainer);
    registerHomeModule(homeContainer);
    registerProfileModule(profileContainer);
    registerPlanModule(planContainer);
    registerWorkoutsModule(workoutsContainer);
    registerNutritionModule(nutritionContainer);
    registerWaterModule(waterContainer);
    if (AppConfig.isBackendConfigured) {
      // Opened from the confirmation email: finish the sign-in before the first
      // frame, so the session gate sends the person to the questionnaire rather
      // than to a login screen holding a token it cannot use.
      final fromLink =
          WidgetsBinding.instance.platformDispatcher.defaultRouteName;
      await DeepLink.complete(fromLink);
    }
  }
  // Auth is registered in every mode: with no backend its use cases are null and
  // the session is the demo one, which is still one session for the whole app.
  registerAuthModule(authContainer);
  // With neither an API address nor old-project credentials the app runs in demo
  // mode: no repositories, and the screens fall back to their local fixtures.

  runApp(GymApp(locales: locales, decisions: SessionDecisionStore()));
}
