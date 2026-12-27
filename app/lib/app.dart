import 'dart:async';
import 'package:flutter/material.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

import 'core/i18n/locale_controller.dart';
import 'core/i18n/locale_scope.dart';
import 'core/di/service_locator.dart';
import 'core/session/session_decision_store.dart';
import 'core/ui/navigation/route_paths.dart' as paths;
import 'core/ui/navigation/app_router.dart';
import 'core/ui/theme/app_theme.dart';
import 'package:go_router/go_router.dart';

/// Root widget. Screens are reached through the router, whose paths are the
/// constants in route_paths.dart, so one constant can open a given screen
/// (used for design review and screenshots):
///   flutter run --dart-define=START_SCREEN=coaches
///
/// Direction comes from the locale, set here at the root, so Arabic mirrors
/// padding, icons, back arrows and row order for every screen at once. No
/// screen hardcodes a text direction or a left/right alignment.
class GymApp extends StatefulWidget {
  const GymApp({super.key, required this.locales, required this.decisions});

  final LocaleController locales;

  /// Where the app last decided to open, shared by the splash and the router.
  final SessionDecisionStore decisions;

  @override
  State<GymApp> createState() => _GymAppState();
}

class _GymAppState extends State<GymApp> {
  StreamSubscription<void>? _sessionEnded;

  @override
  void initState() {
    super.initState();
    // A session that cannot be refreshed is over: the tokens are already gone,
    // and the sign-in screen is the only screen that can do anything about it.
    _sessionEnded = ServiceLocator.sessionEnded.listen((_) {
      if (mounted) _router.go(paths.signIn);
    });
  }

  @override
  void dispose() {
    _sessionEnded?.cancel();
    super.dispose();
  }

  /// Built once: a router rebuilt with the widget would throw the stack away
  /// every time the language changes.
  late final GoRouter _router = createAppRouter(decisions: widget.decisions);

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.locales,
      builder: (context, _) {
        return LocaleScope(
          controller: widget.locales,
          child: SessionScope(
            store: widget.decisions,
            child: MaterialApp.router(
            onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
            debugShowCheckedModeBanner: false,
            theme: AppTheme.dark,
            locale: widget.locales.locale,
            supportedLocales: LocaleController.supported,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
              routerConfig: _router,
            ),
          ),
        );
      },
    );
  }
}
