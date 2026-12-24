import 'package:flutter/material.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../auth_cubit.dart';
import '../screens/register_screen.dart';
import '../screens/sign_in_screen.dart';

/// The fork: the two pills and whichever of the two screens is under them.
///
/// It owns which side is showing, so a tap on a pill redraws the pills and the
/// screen below and nothing else.
class AuthSwitch extends StatefulWidget {
  const AuthSwitch({
    super.key,
    this.controller,
    this.onSignedUp,
    this.onSignedIn,
  });

  final AuthCubit? controller;
  final void Function(String fullName, String email, String password)?
      onSignedUp;
  final VoidCallback? onSignedIn;

  @override
  State<AuthSwitch> createState() => _AuthSwitchState();
}

class _AuthSwitchState extends State<AuthSwitch> {
  bool _signIn = false;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Column(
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
