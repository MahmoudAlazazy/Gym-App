import 'package:flutter/material.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../auth_controller.dart';
import 'register_screen.dart';
import 'sign_in_screen.dart';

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

  final AuthController? controller;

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
  bool _signIn = false;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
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
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
              child: _switch(t),
            ),
            Expanded(
              child: _signIn
                  ? SignInScreen(
                      controller: widget.controller,
                      onSignedIn: widget.onSignedIn,
                      onRegister: () => setState(() => _signIn = false),
                    )
                  : RegisterScreen(
                      controller: widget.controller,
                      onContinue: widget.onSignedUp,
                      onGoToSignIn: () => setState(() => _signIn = true),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  /// Two pills, one selected. Not a tab bar: there are two states and no pages.
  Widget _switch(AppLocalizations t) {
    return Container(
      height: 44,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.surfaceDeep,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.hairline),
      ),
      child: Row(
        children: [
          Expanded(
              child: _pill(t.registerTab, !_signIn,
                  () => setState(() => _signIn = false))),
          Expanded(
              child: _pill(
                  t.signInTab, _signIn, () => setState(() => _signIn = true))),
        ],
      ),
    );
  }

  Widget _pill(String label, bool active, VoidCallback onTap) =>
      GestureDetector(
        onTap: onTap,
        child: Container(
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active ? AppColors.red : Colors.transparent,
            borderRadius: BorderRadius.circular(9),
          ),
          child: Text(label,
              style: AppTypography.label
                  .copyWith(fontSize: 12.5, fontWeight: FontWeight.w700)),
        ),
      );
}
