import 'package:flutter/material.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

import '../../../../core/error/app_exception.dart';
import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../onboarding/presentation/widgets/questionnaire_scaffold.dart';
import '../auth_controller.dart';
import 'verify_email_screen.dart';

/// "Create Your Account" - the client's own reference, step 1 of his five.
///
/// The fields are real now: a submit goes through [AuthController.signUp], and
/// the screen says exactly what came back. Three outcomes, three messages:
/// signed in, needs to confirm the address, or failed with the server's reason.
/// A failed sign-up leaves nobody looking signed in.
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({
    super.key,
    this.controller,
    this.onSignedUp,
    this.onGoToSignIn,
    this.initialEmail,
  });

  final AuthController? controller;

  /// Called once a session exists, so the journey can continue to the
  /// questionnaire. Not called when confirmation is still needed.
  final VoidCallback? onSignedUp;

  /// The way back for someone who already has an account.
  final VoidCallback? onGoToSignIn;

  /// Carried over from the account type screen, so he does not type it twice.
  final String? initialEmail;

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _name = TextEditingController();
  late final TextEditingController _email =
      TextEditingController(text: widget.initialEmail ?? '');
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
    if (controller == null || !controller.canSignUp) {
      // No backend in this build: nothing is created, and the screen says so
      // instead of blaming the account. Without this the missing use case comes
      // back as a plain false and reads as a failed sign-up.
      setState(() => _notice = t.signUpNoBackend);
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
      // The account does not exist yet: the server emailed a code and the
      // person has to type it on the next screen.
      setState(() => _notice = t.confirmYourEmail);
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => VerifyEmailScreen(
            controller: controller,
            onVerified: widget.onSignedUp,
          ),
        ),
      );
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
      if (message.contains('rate limit') || message.contains('too many')) {
        return t.signUpRateLimited;
      }
      if (message.contains('invalid') && message.contains('email')) {
        return t.signUpEmailRejected;
      }
      if (message.contains('password')) return t.passwordRejected;
      if (message.contains('socket') ||
          message.contains('connection') ||
          message.contains('network') ||
          message.contains('timed out')) {
        return t.signUpNoConnection;
      }
      // Anything else is the server talking to us in its own words. Better a
      // true sentence in English than a generic one that says nothing.
      return failure.message;
    }
    if (failure != null) return failure.toString();
    // No failure object and no session: the screen still has to say what to do.
    return t.signUpNoConnection;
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
      showSteps: false,
      backdrop: 'assets/images/gym_bg.jpg',
      step: 1,
      title: t.createYourAccount,
      subtitle: t.joinCommunity,
      actionLabel: _sending ? t.creatingAccount : t.nextWord,
      onAction: _sending ? null : _submit,
      showArrow: false,
      footer: Column(
        children: [
          if (_problem != null) ...[
            const SizedBox(height: 4),
            Text(_problem!,
                textAlign: TextAlign.center,
                style: AppTypography.caption.copyWith(fontSize: 12, color: AppColors.red)),
          ],
          if (_notice != null) ...[
            const SizedBox(height: 4),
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
