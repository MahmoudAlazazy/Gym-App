import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'core/config/app_config.dart';
import 'core/di/app_scope.dart';
import 'core/i18n/locale_controller.dart';
import 'features/chat/di/chat_module.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final locale = LocaleController();
  await locale.load();
  if (AppConfig.isConfigured) {
    await Supabase.initialize(
      url: AppConfig.supabaseUrl,
      anonKey: AppConfig.supabaseAnonKey,
    );
  }
  registerChatModule(chatContainer, repository: AppScope.chatRepository());
  runApp(FitClubCoachApp(locale: locale));
}
