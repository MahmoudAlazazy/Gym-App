import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'core/config/app_config.dart';
import 'core/config/config_error_app.dart';
import 'core/di/service_locator.dart';
import 'core/i18n/locale_controller.dart';
import 'features/workouts/presentation/widgets/muscle_map_body.dart';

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

  if (AppConfig.isBackendConfigured) {
    await Supabase.initialize(
      url: AppConfig.supabaseUrl,
      publishableKey: AppConfig.supabaseAnonKey,
    );
    ServiceLocator.init();
  }
  // With no credentials the app runs in demo mode: no client, no repositories,
  // and the screens fall back to their local fixtures.

  runApp(GymApp(locales: locales));
}
