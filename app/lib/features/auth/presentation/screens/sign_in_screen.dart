import 'package:flutter/material.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../onboarding/presentation/widgets/questionnaire_scaffold.dart';
import '../auth_cubit.dart';
import '../sign_in_controller.dart';
import 'reset_password_screen.dart';

/// The way back in.
///
/// It exists because registration alone is not a door: a client who signs out,
/// changes phone or comes back a week later needs a way to reach the account he
/// already has. The gate decides where he lands afterwards, so this screen only
/// establishes the session and says what went wrong when it cannot.
class SignInScreen extends StatefulWidget {
  const SignInScreen(
      {super.key,
      this.controller,
      this.onSignedIn,
      this.onRegister,
      this.initialEmail});

  final AuthCubit? controller;

  /// Called once a session exists.
  final VoidCallback? onSignedIn;

  /// Called when he says he has no account yet.
  final VoidCallback? onRegister;

  final String? initialEmail;

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  late final SignInController _page = SignInController(
    cubit: widget.controller,
    initialEmail: widget.initialEmail,
  );

  @override
  void dispose() {
    _page.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    await _page.submit(AppLocalizations.of(context));
    if (!mounted) return;
    if (_page.signedIn) widget.onSignedIn?.call();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _page,
      builder: (context, _) => _form(context),
    );
  }

  Widget _form(BuildContext context) {
    final t = AppLocalizations.of(context);
    return QuestionnaireScaffold(
      showSteps: false,
      backdrop: 'assets/images/gym_bg.jpg',
      step: 1,
      title: t.welcomeBackTitle,
      subtitle: t.signInSubtitle,
      actionLabel: _page.busy ? t.signingIn : t.login,
      onAction: _page.busy ? null : _submit,
      showArrow: false,
      footer: Column(
        children: [
          if (_page.problem != null) ...[
            const SizedBox(height: 4),
            Text(_page.problem!,
                textAlign: TextAlign.center,
                style: AppTypography.caption
                    .copyWith(fontSize: 12, color: AppColors.red)),
          ],
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(t.newHere,
                  style: AppTypography.subtitle.copyWith(fontSize: 12.5)),
              TextButton(
                onPressed: widget.onRegister,
                child: Text(t.registerAsClient,
                    style: AppTypography.label
                        .copyWith(fontSize: 12.5, color: AppColors.red)),
              ),
            ],
          ),
          const SizedBox(height: 2),
          // The way back in sits below the register line, quieter than both
          // actions above it: same scale as the secondary line, no red, and a
          // 44pt tap target so it is easy to hit without looking like the
          // thing to press first.
          SizedBox(
            height: 44,
            child: TextButton(
              style: TextButton.styleFrom(
                minimumSize: const Size(0, 44),
                padding: const EdgeInsets.symmetric(horizontal: 14),
                tapTargetSize: MaterialTapTargetSize.padded,
                foregroundColor: AppColors.textSecondary,
              ),
              onPressed: _page.busy
                  ? null
                  : () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => ResetPasswordScreen(
                            controller: widget.controller,
                            initialEmail: _page.email.text.trim(),
                            // The form underneath already holds the address, so
                            // a finished reset comes back to it and he signs in
                            // with the password he just chose.
                            onFinished: (_) => Navigator.of(context).pop(),
                          ),
                        ),
                      ),
              child: Text(
                t.forgotPassword,
                style: AppTypography.subtitle.copyWith(
                  fontSize: 12.5,
                  color: AppColors.textSecondary,
                  decoration: TextDecoration.underline,
                  decorationColor: AppColors.textSecondary,
                ),
              ),
            ),
          ),
        ],
      ),
      child: Column(
        children: [
          QField(
            icon: Icons.mail_outline,
            hint: t.emailAddress,
            keyboard: TextInputType.emailAddress,
            controller: _page.email,
          ),
          const SizedBox(height: 12),
          QField(
            icon: Icons.lock_outline,
            hint: t.passwordWord,
            obscure: true,
            controller: _page.password,
          ),
        ],
      ),
    );
  }
}
