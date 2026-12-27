<<<<<<< HEAD
// ignore: deprecated_member_use
import 'package:material_ui/material_ui.dart';
=======
import 'package:flutter/material.dart';
>>>>>>> ab07b01fcfeaa46af7939aaf7635c76ba0a69131
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../coach_onboarding/data/coach_application_repository.dart';
import '../../di/auth_module.dart';
import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/auth_surface.dart';
import '../../../../core/ui/widgets/brand_mark.dart';
import '../../../../core/ui/widgets/coach_field.dart';
import '../../../../core/ui/widgets/primary_button.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../../coach_onboarding/presentation/coach_application_flow.dart';
import '../session_cubit.dart';
import '../sign_in_form_cubit.dart';
import 'coach_reset_password_screen.dart';

/// The coach signs in here, with the account he coaches with.
///
/// The block is centred in the screen: a form pushed to the top leaves the
/// bottom third of a phone empty, which reads as a screen that failed to load.
/// The brand sits above it, outside the centred block, so it stays put.
class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key, required this.session});

  final SessionCubit session;

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  final SignInFormCubit _form = SignInFormCubit();

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _form.close();
    super.dispose();
  }

  Future<void> _submit() async {
    final l = AppLocalizations.of(context);
    final email = _email.text.trim();
    final password = _password.text;
    if (email.isEmpty || password.isEmpty) {
      // A missing field is not a failed sign-in: it says what is missing.
      _toast(l.signInMissingFields);
      return;
    }
    FocusScope.of(context).unfocus();
    final ok = await widget.session.signIn(email: email, password: password);
    if (!mounted) return;
    // A coach whose account is not approved yet is not a failed sign-in: the
    // gate is already showing him why he is waiting, so nothing is toasted here.
    if (!ok &&
        widget.session.stage != SessionStage.notCoach &&
        widget.session.stage != SessionStage.notApproved) {
      _toast(l.signInFailed);
    }
  }

  void _toast(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: ScriptText(message)));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return BlocBuilder<SignInFormCubit, SignInFormState>(
      bloc: _form,
      builder: (context, form) => _screen(l, form),
    );
  }

  Widget _screen(AppLocalizations l, SignInFormState form) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Full bleed, held to the right of the frame so the rack and the red
          // light stay in shot at any screen height.
          Image.asset('assets/images/auth_bg.jpg',
              fit: BoxFit.cover, alignment: Alignment.centerRight),
          // The scrim is lighter at the top, where only the brand sits, and
          // closes to solid where the fields and the button are.
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xA6050505),
                  Color(0xE6050505),
                  Color(0xE6050505),
                  Color(0xF2050505),
                ],
                stops: [0.0, 0.35, 0.72, 1.0],
              ),
            ),
          ),
          AuthSafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(22, 26, 22, 26),
              child: Column(
                children: [
                  Row(
                    children: [
                      const BrandMark(size: 46),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('FIT CLUB',
                              style: AppTypography.screenTitle
                                  .copyWith(fontSize: 22, height: 1)),
                          Text('COACH',
                              style: AppTypography.caption.copyWith(
                                  fontSize: 9.5,
                                  letterSpacing: 3,
                                  color: AppColors.red,
                                  fontWeight: FontWeight.w700)),
                        ],
                      ),
                    ],
                  ),
                  Expanded(
                    // Centred in what is left under the brand: a form pinned to
                    // the top leaves the bottom of a phone empty, and that reads
                    // as a screen that failed to load. The scroll view is the
                    // fallback for a short screen or a large text scale.
                    child: LayoutBuilder(
                      builder: (context, box) => SingleChildScrollView(
                        child: ConstrainedBox(
                          constraints: BoxConstraints(minHeight: box.maxHeight),
                          child: Center(
                            child: BlocBuilder<SessionCubit, SessionState>(
                          bloc: widget.session,
                          builder: (context, _) => Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(l.signInTitle,
                                  style: AppTypography.screenTitleFor(
                                      Directionality.of(context))),
                              const SizedBox(height: 10),
                              ScriptText(l.signInSubtitle,
                                  style: AppTypography.subtitle
                                      .copyWith(fontSize: 13, height: 1.5)),
                              const SizedBox(height: 26),
                              CoachField(
                                label: l.emailLabel,
                                controller: _email,
                                icon: Icons.mail_outline,
                                labelInside: true,
                                keyboardType: TextInputType.emailAddress,
                                textInputAction: TextInputAction.next,
                              ),
                              const SizedBox(height: 12),
                              CoachField(
                                label: l.passwordLabel,
                                controller: _password,
                                icon: Icons.lock_outline,
                                labelInside: true,
                                suffix: IconButton(
                                  onPressed: _form.toggleObscure,
                                  icon: Icon(
                                    form.obscure
                                        ? Icons.visibility_outlined
                                        : Icons.visibility_off_outlined,
                                    size: 18,
                                    color: AppColors.textDim,
                                  ),
                                ),
                                onChanged: (_) {},
                              ),
                              const SizedBox(height: 24),
                              PrimaryButton(
                                label: widget.session.busy ? l.signingIn : l.signIn,
                                onPressed: widget.session.busy ? null : _submit,
                              ),
                              const SizedBox(height: 18),
                              Row(
                                children: [
                                  const Icon(Icons.info_outline,
                                      size: 15, color: AppColors.textDim),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: ScriptText(l.notCoachBody,
                                        style: AppTypography.caption.copyWith(
                                            fontSize: 11,
                                            height: 1.5,
                                            color: AppColors.textDim)),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              // The way in for a coach who has no account yet.
                              TextButton(
                                onPressed: () => Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) => CoachApplicationFlow(
                                      repository: authContainer<CoachApplicationRepository>(),
                                    ),
                                  ),
                                ),
                                child: ScriptText(l.registerAsCoach,
                                    style: AppTypography.caption.copyWith(
                                        fontSize: 12.5, color: AppColors.red)),
                              ),
                              // The way back in: quieter than the button and the
                              // register line, on the same scale as the note
                              // above it, with a 44pt target of its own.
                              SizedBox(
                                height: 44,
                                child: TextButton(
                                  onPressed: widget.session.busy
                                      ? null
                                      : () => Navigator.of(context).push(
                                            MaterialPageRoute<void>(
                                              builder: (_) => CoachResetPasswordScreen(
                                                session: widget.session,
                                                initialEmail: _email.text.trim(),
                                              ),
                                            ),
                                          ),
                                  child: ScriptText(l.forgotPassword,
                                      style: AppTypography.caption.copyWith(
                                        fontSize: 12.5,
                                        color: AppColors.textDim,
                                        decoration: TextDecoration.underline,
                                        decorationColor: AppColors.textDim,
                                      )),
                                ),
                              ),
                            ],
                          ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
