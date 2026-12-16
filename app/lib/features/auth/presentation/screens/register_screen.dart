import 'package:flutter/material.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../onboarding/presentation/widgets/questionnaire_scaffold.dart';
import '../auth_controller.dart';

/// "Create Your Account" - step 1 of five.
///
/// This screen creates nothing. It checks the form, hands the name, address and
/// password to the caller, and the account is created at the end of the
/// questionnaire, once the person has finished every step. An attempt that stops
/// here leaves no user on the server: a registration that was never finished is
/// not a registration.
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({
    super.key,
    this.controller,
    this.onContinue,
    this.onGoToSignIn,
    this.initialEmail,
    this.initialName,
  });

  final AuthController? controller;

  /// Called with a valid form: the caller keeps the details and moves on to the
  /// questionnaire. Nothing has been sent anywhere yet.
  final void Function(String fullName, String email, String password)?
      onContinue;

  /// The way back for someone who already has an account.
  final VoidCallback? onGoToSignIn;

  /// Carried over from the account type screen, so he does not type it twice.
  final String? initialEmail;

  /// Filled back in when he comes back to change an address the server refused.
  final String? initialName;

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  late final TextEditingController _name =
      TextEditingController(text: widget.initialName ?? '');
  late final TextEditingController _email =
      TextEditingController(text: widget.initialEmail ?? '');
  final _password = TextEditingController();
  final _confirm = TextEditingController();

  bool _showPassword = false;
  String? _problem;
  String? _notice;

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
      // No backend in this build: nothing can be created at the end either, and
      // the screen says so instead of letting the flow finish into nothing.
      setState(() => _notice = t.signUpNoBackend);
      return;
    }

    widget.onContinue?.call(_name.text.trim(), email, _password.text);
  }

  /// A real toggle, not decoration: it flips both password fields.
  Widget _eye() => GestureDetector(
        onTap: () => setState(() => _showPassword = !_showPassword),
        child: Icon(
          _showPassword
              ? Icons.visibility_off_outlined
              : Icons.visibility_outlined,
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
      actionLabel: t.nextWord,
      onAction: _submit,
      showArrow: false,
      footer: Column(
        children: [
          if (_problem != null) ...[
            const SizedBox(height: 4),
            Text(_problem!,
                textAlign: TextAlign.center,
                style: AppTypography.caption
                    .copyWith(fontSize: 12, color: AppColors.red)),
          ],
          if (_notice != null) ...[
            const SizedBox(height: 4),
            Text(_notice!,
                textAlign: TextAlign.center,
                style: AppTypography.caption
                    .copyWith(fontSize: 12, color: AppColors.gold)),
          ],
        ],
      ),
      child: Column(
        children: [
          QField(
              icon: Icons.person_outline,
              hint: t.fullNameLabel,
              controller: _name),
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
