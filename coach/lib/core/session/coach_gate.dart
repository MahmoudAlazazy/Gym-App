import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../features/auth/di/auth_module.dart';
import '../../features/auth/presentation/screens/awaiting_approval_screen.dart';
import '../../features/auth/presentation/screens/not_a_coach_screen.dart';
import '../../features/auth/presentation/screens/onboarding_screen.dart';
import '../../features/auth/presentation/screens/session_unreachable_screen.dart';
import '../../features/auth/presentation/screens/sign_in_screen.dart';
import '../../features/auth/presentation/screens/splash_screen.dart';
import '../../features/auth/presentation/session_cubit.dart';
import '../../l10n/generated/app_localizations.dart';
import '../ui/navigation/root_shell.dart';

/// Decides what the app opens on: the splash while the stored session is read,
/// the walkthrough the first time this install runs, sign-in when there is no
/// session, a plain refusal when the account is not a coach, and the coach's own
/// shell when it is.
class CoachGate extends StatefulWidget {
  const CoachGate({super.key});

  @override
  State<CoachGate> createState() => _CoachGateState();
}

class _CoachGateState extends State<CoachGate> {
  SessionCubit? _session;
  StreamSubscription<SessionState>? _watch;
  bool? _seenWalkthrough;

  /// Set once the walkthrough has been through, so it never comes back on its
  /// own: a coach who signs out lands on sign-in, not on the slides again.
  static const String _walkthroughKey = 'coach_walkthrough_seen';

  @override
  void initState() {
    super.initState();
    _readWalkthrough();
  }

  Future<void> _readWalkthrough() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() => _seenWalkthrough = prefs.getBool(_walkthroughKey) ?? false);
  }

  Future<void> _finishWalkthrough() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_walkthroughKey, true);
    if (!mounted) return;
    setState(() => _seenWalkthrough = true);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final existing = _session;
    if (existing != null) return;
    final controller = authContainer<SessionCubit>();
    _session = controller;
    // A session that ends while he is inside the app - a refresh the server
    // refused - has to land him on sign-in, not leave him on a screen whose
    // every call will now fail.
    _watch = controller.stream.listen((state) {
      if (!mounted || state.stage != SessionStage.signedOut) return;
      final navigator = Navigator.of(context);
      if (navigator.canPop()) navigator.popUntil((route) => route.isFirst);
    });
    // The first read of the stored session; nothing is shown until it answers.
    controller.restore();
  }

  @override
  void dispose() {
    _watch?.cancel();
    _session?.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final session = _session;
    if (session == null || _seenWalkthrough == null) return const SplashScreen();
    if (_seenWalkthrough == false) {
      return OnboardingScreen(onFinish: _finishWalkthrough);
    }
    return BlocBuilder<SessionCubit, SessionState>(
      bloc: session,
      builder: (context, _) {
        switch (session.stage) {
          case SessionStage.loading:
            return const SplashScreen();
          case SessionStage.signedOut:
            return SignInScreen(session: session);
          case SessionStage.unreachable:
            // Kept apart from signedOut on purpose: the token is still there.
            return SessionUnreachableScreen(session: session);
          case SessionStage.notCoach:
            return NotACoachScreen(session: session);
          case SessionStage.notApproved:
            // Signed in, not a coach yet: the real status, and nothing behind it.
            return AwaitingApprovalScreen(session: session);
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
