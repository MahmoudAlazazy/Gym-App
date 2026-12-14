import 'package:flutter/material.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

import '../../../../core/error/app_exception.dart';
import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../onboarding/presentation/widgets/questionnaire_scaffold.dart';
import '../auth_controller.dart';

/// The way back in when the password is gone.
///
/// Two steps in one screen: the email, then the six-digit code with the new
/// password. A wrong or expired code says so and leaves the resend within reach.
/// A successful reset signs the person in - [onSignedIn] is what opens the app -
/// so nobody is dropped back at a login form with no explanation.
class ResetPasswordScreen extends StatefulWidget {
  const ResetPasswordScreen({super.key, this.controller, this.onSignedIn, this.initialEmail});

  final AuthController? controller;
  final VoidCallback? onSignedIn;
  final String? initialEmail;

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  late final TextEditingController _email = TextEditingController(text: widget.initialEmail ?? '');
  final _code = TextEditingController();
  final _password = TextEditingController();
  bool _codeSent = false;
  bool _busy = false;
  String? _problem;
  String? _notice;

  @override
  void dispose() {
    _email.dispose();
    _code.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _sendCode() async {
    final t = AppLocalizations.of(context);
    setState(() {
      _problem = null;
      _notice = null;
    });
    final email = _email.text.trim();
    if (!email.contains('@') || !email.contains('.')) {
      setState(() => _problem = t.enterValidEmail);
      return;
    }
    final controller = widget.controller;
    if (controller == null) {
      setState(() => _problem = t.demoNothingSaved);
      return;
    }
    setState(() => _busy = true);
    final ok = await controller.requestPasswordReset(email);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _codeSent = ok;
      if (!ok) {
        final failure = controller.failure;
        _problem = failure is AppException ? failure.message : t.signInFailed;
      }
    });
  }

  Future<void> _reset() async {
    final t = AppLocalizations.of(context);
    setState(() {
      _problem = null;
      _notice = null;
    });
    if (_code.text.trim().length < 4) {
      setState(() => _problem = t.codeWord);
      return;
    }
    if (_password.text.length < 6) {
      setState(() => _problem = t.passwordTooShort);
      return;
    }
    final controller = widget.controller;
    if (controller == null) return;
    setState(() => _busy = true);
    final ok = await controller.resetPassword(_code.text.trim(), _password.text);
    if (!mounted) return;
    setState(() => _busy = false);
    if (!ok || controller.user == null) {
      final failure = controller.failure;
      setState(() => _problem = failure is AppException ? failure.message : t.codeRejected);
      return;
    }
    widget.onSignedIn?.call();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return QuestionnaireScaffold(
      showSteps: false,
      backdrop: 'assets/images/gym_bg.jpg',
      step: 1,
      title: _codeSent ? t.resetTitle : t.forgotTitle,
      subtitle: _codeSent ? _email.text.trim() : t.forgotBody,
      actionLabel: _codeSent ? t.resetAction : t.sendCode,
      onAction: _busy ? null : (_codeSent ? _reset : _sendCode),
      showArrow: false,
      footer: Column(
        children: [
          if (_notice != null) ...[
            const SizedBox(height: 4),
            Text(_notice!,
                textAlign: TextAlign.center,
                style: AppTypography.caption.copyWith(fontSize: 12, color: AppColors.green)),
          ],
          if (_problem != null) ...[
            const SizedBox(height: 4),
            Text(_problem!,
                textAlign: TextAlign.center,
                style: AppTypography.caption.copyWith(fontSize: 12, color: AppColors.red)),
          ],
          if (_codeSent) ...[
            const SizedBox(height: 6),
            TextButton(
              onPressed: _busy ? null : _sendCode,
              child: Text(t.sendCode,
                  style: AppTypography.label.copyWith(fontSize: 12.5, color: AppColors.red)),
            ),
          ],
        ],
      ),
      child: Column(
        children: [
          QField(
            icon: Icons.mail_outline,
            hint: t.emailAddress,
            keyboard: TextInputType.emailAddress,
            controller: _email,
          ),
          if (_codeSent) ...[
            const SizedBox(height: 12),
            QField(
              icon: Icons.password_outlined,
              hint: t.codeWord,
              keyboard: TextInputType.number,
              controller: _code,
            ),
            const SizedBox(height: 12),
            QField(
              icon: Icons.lock_outline,
              hint: t.newPasswordWord,
              obscure: true,
              controller: _password,
            ),
          ],
        ],
      ),
    );
  }
}
