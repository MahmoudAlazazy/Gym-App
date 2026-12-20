import 'package:flutter/material.dart';

import 'app.dart';
import 'core/i18n/locale_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final locale = LocaleController();
  await locale.load();
  runApp(FitClubCoachApp(locale: locale));
}
