import 'package:flutter/material.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../onboarding/presentation/widgets/questionnaire_scaffold.dart';
import '../auth_cubit.dart';
import '../register_form_controller.dart';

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

  final AuthCubit? controller;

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
  late final RegisterFormController _form = RegisterFormController(
    cubit: widget.controller,
    initialEmail: widget.initialEmail,
    initialName: widget.initialName,
  );

  @override
  void dispose() {
    _form.dispose();
    super.dispose();
  }

  void _submit() {
    final details = _form.submit(AppLocalizations.of(context));
    if (details == null) return;
    widget.onContinue?.call(details.name, details.email, details.password);
  }

  /// A real toggle, not decoration: it flips both password fields.
  Widget _eye() => GestureDetector(
        onTap: _form.togglePassword,
        child: Icon(
          _form.showPassword
              ? Icons.visibility_off_outlined
              : Icons.visibility_outlined,
          size: 18,
          color: AppColors.textDim,
        ),
      );

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _form,
      builder: (context, _) => _page(context),
    );
  }

  Widget _page(BuildContext context) {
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
          if (_form.problem != null) ...[
            const SizedBox(height: 4),
            Text(_form.problem!,
                textAlign: TextAlign.center,
                style: AppTypography.caption
                    .copyWith(fontSize: 12, color: AppColors.red)),
          ],
          if (_form.notice != null) ...[
            const SizedBox(height: 4),
            Text(_form.notice!,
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
              controller: _form.name),
          const SizedBox(height: 12),
          QField(
            icon: Icons.mail_outline,
            hint: t.emailAddress,
            keyboard: TextInputType.emailAddress,
            controller: _form.email,
          ),
          const SizedBox(height: 12),
          QField(
            icon: Icons.lock_outline,
            hint: t.passwordWord,
            obscure: !_form.showPassword,
            controller: _form.password,
            trailing: _eye(),
          ),
          const SizedBox(height: 12),
          QField(
            icon: Icons.lock_outline,
            hint: t.confirmPassword,
            obscure: !_form.showPassword,
            controller: _form.confirm,
            trailing: _eye(),
          ),
        ],
      ),
    );
  }
}
