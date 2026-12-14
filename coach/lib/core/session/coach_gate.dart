import 'package:flutter/material.dart';

import '../../features/auth/presentation/screens/not_a_coach_screen.dart';
import '../../features/auth/presentation/screens/sign_in_screen.dart';
import '../../features/auth/presentation/screens/splash_screen.dart';
import '../../features/auth/presentation/session_controller.dart';
import '../../l10n/generated/app_localizations.dart';
import '../di/app_scope.dart';
import '../ui/navigation/root_shell.dart';

/// Decides what the app opens on: the splash while the stored session is read,
/// sign-in when there is none, a plain refusal when the account is not a coach,
/// and the coach's own shell when it is.
class CoachGate extends StatefulWidget {
  const CoachGate({super.key});

  @override
  State<CoachGate> createState() => _CoachGateState();
}

class _CoachGateState extends State<CoachGate> {
  SessionController? _session;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final existing = _session;
    if (existing != null) return;
    final controller = SessionController(AppScope.of(context).coach);
    _session = controller;
    // The first read of the stored session; nothing is shown until it answers.
    controller.restore();
  }

  @override
  void dispose() {
    _session?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final session = _session;
    if (session == null) return const SplashScreen();
    return AnimatedBuilder(
      animation: session,
      builder: (context, _) {
        switch (session.stage) {
          case SessionStage.loading:
            return const SplashScreen();
          case SessionStage.signedOut:
            return SignInScreen(session: session);
          case SessionStage.notCoach:
            return NotACoachScreen(session: session);
          case SessionStage.ready:
            final l = AppLocalizations.of(context);
            return RootShell(
              key: ValueKey(session.profile?.id),
              session: session,
              title: l.appTitle,
            );
        }
      },
    );
  }
}
