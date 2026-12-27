import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/auth_surface.dart';
import '../../../../core/ui/widgets/primary_button.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../account_form_cubit.dart';
import '../widgets/coach_fields.dart';

/// The account the application will belong to. A coach arrives here with
/// nothing: the coach app is where he registers, so it is where he types the
/// address and password. They are kept, not sent - the account is created on the
/// last step of the application, once the whole form is filled in.
class AccountScreen extends StatefulWidget {
  const AccountScreen({super.key, required this.onContinue, this.onSignIn});

  final void Function(String email, String password) onContinue;
  final VoidCallback? onSignIn;

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  final AccountFormCubit _cubit = AccountFormCubit();

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _cubit.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return BlocBuilder<AccountFormCubit, AccountFormState>(
      bloc: _cubit,
      builder: (context, form) => _screen(l, form),
    );
  }

  Widget _screen(AppLocalizations l, AccountFormState form) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset('assets/images/auth_bg.jpg',
              fit: BoxFit.cover, alignment: Alignment.centerRight),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xB3050505), Color(0xCC050505), Color(0xE6050505)],
                stops: [0.0, 0.5, 1.0],
              ),
            ),
          ),
          AuthSafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) => SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight - 48),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ScriptText(l.createCoachAccount,
                          textAlign: TextAlign.center,
                          style: AppTypography.title.copyWith(fontSize: 20)),
                      const SizedBox(height: 8),
                      ScriptText(l.createCoachAccountBody,
                          textAlign: TextAlign.center,
                          style: AppTypography.subtitle.copyWith(
                              fontSize: 13, height: 1.5, color: AppColors.textSecondary)),
                      const SizedBox(height: 24),
                      CoachField(
                        icon: Icons.mail_outline,
                        label: l.emailAddress,
                        controller: _email,
                        keyboard: TextInputType.emailAddress,
                        onChanged: _cubit.setEmail,
                      ),
                      const SizedBox(height: 12),
                      CoachField(
                        icon: Icons.lock_outline,
                        label: l.password,
                        controller: _password,
                        obscure: form.obscure,
                        onChanged: _cubit.setPassword,
                        trailing: GestureDetector(
                          onTap: _cubit.toggleObscure,
                          child: Icon(
                              form.obscure
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                              size: 18,
                              color: AppColors.textDim),
                        ),
                      ),
                      const SizedBox(height: 22),
                      PrimaryButton(
                        label: l.continueLabel,
                        onPressed: !form.ready ? null : () => widget.onContinue(_email.text.trim(), _password.text),
                      ),
                      const SizedBox(height: 10),
                      TextButton(
                        onPressed: widget.onSignIn,
                        child: ScriptText(l.alreadyHaveAccount,
                            style: AppTypography.caption.copyWith(
                                fontSize: 12.5, color: AppColors.textSecondary)),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
