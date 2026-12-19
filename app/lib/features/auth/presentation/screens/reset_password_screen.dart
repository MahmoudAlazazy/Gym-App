import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../onboarding/presentation/widgets/questionnaire_scaffold.dart';
import '../auth_cubit.dart';

/// The way back in when the password is gone.
///
/// Two steps in one screen: the email, then the six-digit code with the new
/// password. A wrong or expired code says so and leaves the resend in reach. A
/// successful reset signs the person in and opens the app through [onSignedIn],
/// after a confirmation that says what happened, so nobody lands back at a login
/// form with no explanation.
class ResetPasswordScreen extends StatefulWidget {
  const ResetPasswordScreen({
    super.key,
    this.controller,
    this.onSignedIn,
    this.initialEmail,
    this.handoff = const Duration(milliseconds: 800),
  });

  final AuthCubit? controller;
  final VoidCallback? onSignedIn;
  final String? initialEmail;

  /// How long the confirmation stays up before the app opens. A test sets it to
  /// zero; a person needs it long enough to read one line.
  final Duration handoff;

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  late final TextEditingController _email =
      TextEditingController(text: widget.initialEmail ?? '');
  final _code = TextEditingController();
  final _password = TextEditingController();
  bool _codeSent = false;
  bool _done = false;
  String? _problem;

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
    final ok = await controller.requestPasswordReset(email);
    if (!mounted) return;
    setState(() {
      _codeSent = ok;
      if (!ok) {
        final failure = controller.state.failure;
        _problem = failure?.message ?? t.signInFailed;
      }
    });
  }

  Future<void> _reset() async {
    final t = AppLocalizations.of(context);
    setState(() {
      _problem = null;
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
    final ok =
        await controller.resetPassword(_code.text.trim(), _password.text);
    if (!mounted) return;
    if (!ok || controller.state.user == null) {
      final failure = controller.state.failure;
      setState(() => _problem =
          failure?.message ?? t.codeRejected);
      return;
    }
    setState(() => _done = true);
    await Future<void>.delayed(widget.handoff);
    if (!mounted) return;
    widget.onSignedIn?.call();
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    if (controller == null) return _body(context, busy: false);
    return BlocBuilder<AuthCubit, AuthState>(
      bloc: controller,
      builder: (context, state) => _body(context, busy: state.busy),
    );
  }

  Widget _body(BuildContext context, {required bool busy}) {
    final t = AppLocalizations.of(context);
    return QuestionnaireScaffold(
      showSteps: false,
      backdrop: 'assets/images/gym_bg.jpg',
      step: 1,
      title: _codeSent ? t.resetTitle : t.forgotTitle,
      subtitle: _codeSent ? _email.text.trim() : t.forgotBody,
      actionLabel: _codeSent ? t.resetAction : t.sendCode,
      onAction: (busy || _done) ? null : (_codeSent ? _reset : _sendCode),
      showArrow: false,
      footer: Column(
        children: [
          if (_done) ...[
            const SizedBox(height: 4),
            Text(t.resetDone,
                textAlign: TextAlign.center,
                style: AppTypography.caption
                    .copyWith(fontSize: 12, color: AppColors.green)),
          ],
          if (_problem != null) ...[
            const SizedBox(height: 4),
            Text(_problem!,
                textAlign: TextAlign.center,
                style: AppTypography.caption
                    .copyWith(fontSize: 12, color: AppColors.red)),
          ],
          if (_codeSent && !_done) ...[
            const SizedBox(height: 6),
            TextButton(
              onPressed: busy ? null : _sendCode,
              child: Text(t.sendCode,
                  style: AppTypography.label
                      .copyWith(fontSize: 12.5, color: AppColors.red)),
            ),
          ],
        ],
      ),
      child: Column(
        children: [
          // On the first step the address is the input. On the code step the
          // address is a statement in the subtitle, so it is not shown twice.
          if (!_codeSent) ...[
            QField(
              icon: Icons.mail_outline,
              hint: t.emailAddress,
              keyboard: TextInputType.emailAddress,
              controller: _email,
            ),
          ] else ...[
            QField(
              icon: Icons.pin_outlined,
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
