import 'package:flutter/material.dart';

import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/brand_mark.dart';
import '../../../../core/ui/widgets/coach_field.dart';
import '../../../../core/ui/widgets/primary_button.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../session_controller.dart';

/// The coach signs in here, with the account he coaches with.
class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key, required this.session});

  final SessionController session;

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _obscure = true;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final l = AppLocalizations.of(context);
    final email = _email.text.trim();
    final password = _password.text;
    if (email.isEmpty || password.isEmpty) {
      _toast(l.signInFailed);
      return;
    }
    FocusScope.of(context).unfocus();
    final ok = await widget.session.signIn(email: email, password: password);
    if (!mounted) return;
    if (!ok && widget.session.stage != SessionStage.notCoach) {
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
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset('assets/images/gym_bg.jpg', fit: BoxFit.cover),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xF2050505), Color(0xFF050505)],
                stops: [0.05, 0.55],
              ),
            ),
          ),
          SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(22, 30, 22, 24),
              children: [
                Row(
                  children: [
                    const BrandMark(size: 46),
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('FIT CLUB',
                            style: AppTypography.screenTitle.copyWith(fontSize: 22, height: 1)),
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
                const SizedBox(height: 46),
                AnimatedBuilder(
                  animation: widget.session,
                  builder: (context, _) => Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(l.signInTitle,
                          style: AppTypography.screenTitleFor(Directionality.of(context))),
                      const SizedBox(height: 10),
                      ScriptText(l.signInSubtitle,
                          style: AppTypography.subtitle.copyWith(fontSize: 13, height: 1.5)),
                      const SizedBox(height: 26),
                      CoachField(
                        label: l.emailLabel,
                        controller: _email,
                        hint: 'coach@fitclub.app',
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                      ),
                      const SizedBox(height: 16),
                      CoachField(
                        label: l.passwordLabel,
                        controller: _password,
                        hint: '••••••••',
                        suffix: IconButton(
                          onPressed: () => setState(() => _obscure = !_obscure),
                          icon: Icon(
                            _obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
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
                          const Icon(Icons.info_outline, size: 15, color: AppColors.textDim),
                          const SizedBox(width: 8),
                          Expanded(
                            child: ScriptText(l.notCoachBody,
                                style: AppTypography.caption
                                    .copyWith(fontSize: 11, height: 1.5, color: AppColors.textDim)),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
