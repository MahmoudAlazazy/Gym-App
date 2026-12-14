import 'package:flutter/material.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';
import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../onboarding/presentation/widgets/questionnaire_scaffold.dart';

/// "Create Your Account" — the client's own reference, step 1 of his five.
class RegisterScreen extends StatelessWidget {
  const RegisterScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return QuestionnaireScaffold(
      step: 1,
      title: AppLocalizations.of(context).createYourAccount,
      subtitle: AppLocalizations.of(context).joinCommunity,
      actionLabel: 'Next',
      showArrow: false,
      footer: Column(
        children: [
          Row(
            children: [
              const Expanded(child: Divider(color: AppColors.hairline)),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text(AppLocalizations.of(context).orContinueWith,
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
                  label: AppLocalizations.of(context).google,
                  child: Image.asset('assets/images/google_g.png', width: 18, height: 18),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _SocialButton(
                  label: AppLocalizations.of(context).apple,
                  child: const Icon(Icons.apple, size: 20, color: Colors.white),
                ),
              ),
            ],
          ),
        ],
      ),
      child: const Column(
        children: [
          QField(icon: Icons.person_outline, hint: 'Full Name'),
          SizedBox(height: 12),
          QField(icon: Icons.mail_outline, hint: 'Email Address', keyboard: TextInputType.emailAddress),
          SizedBox(height: 12),
          QField(
            icon: Icons.lock_outline,
            hint: 'Password',
            obscure: true,
            trailing: Icon(Icons.visibility_outlined, size: 18, color: AppColors.textDim),
          ),
          SizedBox(height: 12),
          QField(
            icon: Icons.lock_outline,
            hint: 'Confirm Password',
            obscure: true,
            trailing: Icon(Icons.visibility_outlined, size: 18, color: AppColors.textDim),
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
