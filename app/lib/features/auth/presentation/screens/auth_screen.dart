import 'package:flutter/material.dart';

import '../../../../core/ui/theme/app_colors.dart';
import '../auth_cubit.dart';
import '../widgets/auth_switch.dart';

/// The screen after the fork: sign up or sign in, on one screen with a switch.
///
/// The account type he picked before this screen is carried in and out again, so
/// backing out or switching to sign-in does not lose it. What it decides is the
/// destination: a coach goes on to the application, a client to the
/// questionnaire. For an existing account the database has the last word, which
/// is why sign-in ends with the session gate rather than with the choice.
class AuthScreen extends StatefulWidget {
  const AuthScreen({
    super.key,
    this.controller,
    this.onSignedUp,
    this.onSignedIn,
  });

  final AuthCubit? controller;

  /// Called with a valid registration form: the details are held by the caller
  /// and the journey continues to the questionnaire. Nothing is created yet.
  final void Function(String fullName, String email, String password)?
      onSignedUp;

  /// Called after a successful sign-in. The caller decides the destination from
  /// the session, not from the tap.
  final VoidCallback? onSignedIn;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  @override
  Widget build(BuildContext context) {
    // The switch sits above the child screen's own Scaffold. A Material is not
    // decoration here: without an ancestor Material the labels have no default
    // text style and Flutter draws its debug yellow double underline through
    // them, which must never reach a phone.
    return Material(
      color: AppColors.background,
      // One inset for the whole auth surface: the switch sits below the status
      // bar, and the screen underneath sees the padding already consumed, so
      // nothing is counted twice.
      child: SafeArea(
        bottom: false,
        child: AuthSwitch(
          controller: widget.controller,
          onSignedUp: widget.onSignedUp,
          onSignedIn: widget.onSignedIn,
        ),
      ),
    );
  }
}
