import 'package:flutter/material.dart';

import 'core/di/app_scope.dart';
import 'core/i18n/locale_controller.dart';
import 'core/i18n/locale_scope.dart';
import 'core/session/coach_gate.dart';
import 'core/ui/theme/app_theme.dart';
import 'l10n/generated/app_localizations.dart';

/// The app: language, theme, and the gate that decides between sign-in and the
/// coach's screens.
class FitClubCoachApp extends StatelessWidget {
  const FitClubCoachApp({super.key, required this.locale});

  final LocaleController locale;

  @override
  Widget build(BuildContext context) {
    return LocaleScope(
      controller: locale,
      child: AnimatedBuilder(
        animation: locale,
        builder: (context, _) => AppScope.forThisBuild(
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
            theme: AppTheme.dark,
            locale: locale.locale,
            supportedLocales: LocaleController.supported,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            home: const CoachGate(),
          ),
        ),
      ),
    );
  }
}
