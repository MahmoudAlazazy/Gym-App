import 'package:flutter/material.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

import '../../../../core/error/app_exception.dart';
import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../onboarding/presentation/widgets/questionnaire_scaffold.dart';
import '../auth_controller.dart';

/// "Create Your Account" - the client's own reference, step 1 of his five.
///
/// The fields are real now: a submit goes through [AuthController.signUp], and
/// the screen says exactly what came back. Three outcomes, three messages:
/// signed in, needs to confirm the address, or failed with the server's reason.
/// A failed sign-up leaves nobody looking signed in.
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key, this.controller, this.onSignedUp});

  final AuthController? controller;

  /// Called once a session exists, so the journey can continue to the
  /// questionnaire. Not called when confirmation is still needed.
  final VoidCallback? onSignedUp;

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();

  bool _showPassword = false;
  String? _problem;
  String? _notice;
  bool _sending = false;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final t = AppLocalizations.of(context);
    setState(() {
      _problem = null;
      _notice = null;
    });

    final email = _email.text.trim();
    if (_name.text.trim().isEmpty) {
      setState(() => _problem = t.enterYourName);
      return;
    }
    if (!email.contains('@') || !email.contains('.')) {
      setState(() => _problem = t.enterValidEmail);
      return;
    }
    if (_password.text.length < 6) {
      setState(() => _problem = t.passwordTooShort);
      return;
    }
    if (_password.text != _confirm.text) {
      setState(() => _problem = t.passwordsDoNotMatch);
      return;
    }

    final controller = widget.controller;
    if (controller == null) {
      // No backend: nothing is created, and the screen says so instead of
      // pretending an account exists.
      setState(() => _notice = t.demoNothingSaved);
      return;
    }

    setState(() => _sending = true);
    final ok = await controller.signUp(
      email: email,
      password: _password.text,
      fullName: _name.text.trim(),
    );
    if (!mounted) return;
    setState(() => _sending = false);

    if (controller.needsConfirmation) {
      setState(() => _notice = t.confirmYourEmail);
      return;
    }
    if (!ok || controller.user == null) {
      setState(() => _problem = _reason(controller.failure, t));
      return;
    }
    widget.onSignedUp?.call();
  }

  /// The server's own words when there are any: "already registered" and
  /// "password too short" are different problems and deserve different answers.
  String _reason(Object? failure, AppLocalizations t) {
    if (failure is AppException) {
      final message = failure.message.toLowerCase();
      if (message.contains('already') || message.contains('exists')) {
        return t.emailAlreadyUsed;
      }
      if (message.contains('password')) return t.passwordRejected;
      return failure.message;
    }
    if (failure != null) return failure.toString();
    return t.signUpFailed;
  }

  /// A real toggle, not decoration: it flips both password fields.
  Widget _eye() => GestureDetector(
        onTap: () => setState(() => _showPassword = !_showPassword),
        child: Icon(
          _showPassword ? Icons.visibility_off_outlined : Icons.visibility_outlined,
          size: 18,
          color: AppColors.textDim,
        ),
      );

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return QuestionnaireScaffold(
      step: 1,
      title: t.createYourAccount,
      subtitle: t.joinCommunity,
      actionLabel: _sending ? t.creatingAccount : t.nextWord,
      onAction: _sending ? null : _submit,
      showArrow: false,
      footer: Column(
        children: [
          Row(
            children: [
              const Expanded(child: Divider(color: AppColors.hairline)),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text(t.orContinueWith,
                    style: AppTypography.subtitle.copyWith(fontSize: 12)),
              ),
              const Expanded(child: Divider(color: AppColors.hairline)),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _SocialButton(
                  label: t.google,
                  child: Image.asset('assets/images/google_g.png', width: 18, height: 18),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _SocialButton(
                  label: t.apple,
                  child: const Icon(Icons.apple, size: 20, color: Colors.white),
                ),
              ),
            ],
          ),
          if (_problem != null) ...[
            const SizedBox(height: 14),
            Text(_problem!,
                textAlign: TextAlign.center,
                style: AppTypography.caption.copyWith(fontSize: 12, color: AppColors.red)),
          ],
          if (_notice != null) ...[
            const SizedBox(height: 14),
            Text(_notice!,
                textAlign: TextAlign.center,
                style: AppTypography.caption.copyWith(fontSize: 12, color: AppColors.gold)),
          ],
        ],
      ),
      child: Column(
        children: [
          QField(icon: Icons.person_outline, hint: t.fullNameLabel, controller: _name),
          const SizedBox(height: 12),
          QField(
            icon: Icons.mail_outline,
            hint: t.emailAddress,
            keyboard: TextInputType.emailAddress,
            controller: _email,
          ),
          const SizedBox(height: 12),
          QField(
            icon: Icons.lock_outline,
            hint: t.passwordWord,
            obscure: !_showPassword,
            controller: _password,
            trailing: _eye(),
          ),
          const SizedBox(height: 12),
          QField(
            icon: Icons.lock_outline,
            hint: t.confirmPassword,
            obscure: !_showPassword,
            controller: _confirm,
            trailing: _eye(),
          ),
        ],
      ),
    );
  }
}

class _SocialButton extends StatelessWidget {
  const _SocialButton({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 50,
      decoration: BoxDecoration(
        color: AppColors.surfaceDeep,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.hairline),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          child,
          const SizedBox(width: 9),
          Text(label, style: AppTypography.label.copyWith(fontSize: 14)),
        ],
      ),
    );
  }
}
