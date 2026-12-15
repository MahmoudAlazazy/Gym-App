import 'package:flutter/material.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

import 'core/i18n/locale_controller.dart';
import 'core/i18n/locale_scope.dart';
import 'core/ui/navigation/app_routes.dart';
import 'core/ui/theme/app_theme.dart';

/// Root widget. Screens are reached through [AppRoutes] so one constant can
/// open a given screen (used for design review and screenshots):
///   flutter run --dart-define=START_SCREEN=coaches
///
/// Direction comes from the locale, set here at the root, so Arabic mirrors
/// padding, icons, back arrows and row order for every screen at once. No
/// screen hardcodes a text direction or a left/right alignment.
class GymApp extends StatelessWidget {
  const GymApp({super.key, required this.locales});

  final LocaleController locales;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: locales,
      builder: (context, _) {
        return LocaleScope(
          controller: locales,
          child: MaterialApp(
            onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
            debugShowCheckedModeBanner: false,
            theme: AppTheme.dark,
            locale: locales.locale,
            supportedLocales: LocaleController.supported,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            initialRoute: AppRoutes.startRoute,
            onGenerateRoute: AppRoutes.onGenerateRoute,
          ),
        );
      },
    );
  }
}
