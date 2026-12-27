import 'package:flutter/material.dart';

import 'app.dart';
import 'core/i18n/locale_controller.dart';
import 'core/observability/app_log.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // A failure nobody catches still reaches the log, so a build that threw on a
  // coach's phone leaves a record instead of a silent restart.
  AppLog.install();
  final locale = LocaleController();
  await locale.load();
  runApp(FitClubCoachApp(locale: locale));
}
