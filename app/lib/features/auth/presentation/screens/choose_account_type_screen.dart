import 'package:flutter/material.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';
import '../../../../core/ui/navigation/app_routes.dart';
import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/primary_button.dart';

/// Reference: "Choose Account Type".
/// Measured against his screen at 336x684: 16pt side margins, cards 145x205
/// with a 14pt gap, Continue 56 tall, the two social buttons 52 tall.
class ChooseAccountTypeScreen extends StatefulWidget {
  const ChooseAccountTypeScreen({super.key});

  @override
  State<ChooseAccountTypeScreen> createState() => _ChooseAccountTypeScreenState();
}

class _ChooseAccountTypeScreenState extends State<ChooseAccountTypeScreen> {
  bool _trainer = true;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 35, 16, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Transform.scale(
                scaleX: 0.78,
                child: const Text(
                  'Choose Account Type',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: AppTypography.body,
                    fontSize: 25,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.3,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(height: 15),
              Row(
                children: [
                  Expanded(child: _typeCard(trainer: true)),
                  const SizedBox(width: 14),
                  Expanded(child: _typeCard(trainer: false)),
                ],
              ),
              const SizedBox(height: 22),
              Text(AppLocalizations.of(context).emailAddress, style: AppTypography.label),
              const SizedBox(height: 9),
              Container(
                height: 54,
                padding: const EdgeInsets.symmetric(horizontal: 15),
                decoration: BoxDecoration(
                  color: AppColors.field,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.hairline),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.mail, size: 18, color: Color(0xFF8A8A8C)),
                    const SizedBox(width: 12),
                    Text(
                      'you@example.com',
                      style: AppTypography.label.copyWith(
                        color: AppColors.placeholder,
                        fontWeight: FontWeight.w400,
                        fontSize: 15,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: PrimaryButton(
                  label: AppLocalizations.of(context).continueLabel,
                  height: 56,
                  // A coach goes to the application, a client to the account form.
                  // The role itself is still decided by the database.
                  onPressed: () => Navigator.of(context).pushNamed(
                    _trainer ? AppRoutes.becomeCoach : AppRoutes.register,
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  const Expanded(child: Divider(color: AppColors.hairlineStrong, height: 1, thickness: 1)),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 11),
                    child: Text(AppLocalizations.of(context).orWord, style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                  ),
                  const Expanded(child: Divider(color: AppColors.hairlineStrong, height: 1, thickness: 1)),
                ],
              ),
              const SizedBox(height: 16),
              GhostButton(
                label: AppLocalizations.of(context).continueWithApple,
                height: 52,
                leading: const Icon(Icons.apple, color: Colors.white, size: 21),
              ),
              const SizedBox(height: 11),
              GhostButton(
                label: AppLocalizations.of(context).continueWithGoogle,
                height: 52,
                leading: Image.asset(
                  'assets/images/google_g.png',
                  width: 19,
                  height: 19,
                  filterQuality: FilterQuality.high,
                ),
                onPressed: () {},
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _typeCard({required bool trainer}) {
    final bool selected = _trainer == trainer;
    return GestureDetector(
      onTap: () => setState(() => _trainer = trainer),
      child: Container(
        height: 205,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          color: selected ? null : AppColors.surfaceDeep,
          border: Border.all(
            color: selected ? AppColors.red : AppColors.hairlineStrong,
            width: selected ? 2 : 1,
          ),
          gradient: selected
              ? const RadialGradient(
                  center: Alignment(0, -1.1),
                  radius: 1.35,
                  colors: [Color(0x17E6171F), Color(0xF40B0607)],
                )
              : null,
        ),
        child: Stack(
          children: [
            if (selected) const Positioned(top: 12, right: 12, child: _CheckDot(size: 23)),
            Positioned(
              top: 56,
              left: 0,
              right: 0,
              child: Center(
                child: Icon(
                  trainer ? Icons.fitness_center : Icons.person,
                  size: trainer ? 42 : 42,
                  color: Colors.white,
                ),
              ),
            ),
            Positioned(
              top: 116,
              left: 0,
              right: 0,
              child: Text(
                trainer ? 'I want to\ntrain' : 'I am a\ncoach',
                textAlign: TextAlign.center,
                style: AppTypography.title.copyWith(fontSize: 17, height: 1.25),
              ),
            ),
            Positioned(
              right: 13,
              bottom: 14,
              child: selected
                  ? const _CheckDot(size: 23)
                  : Container(
                      width: 23,
                      height: 23,
                      decoration: const BoxDecoration(color: AppColors.surfaceRaised, shape: BoxShape.circle),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CheckDot extends StatelessWidget {
  const _CheckDot({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(color: AppColors.red, shape: BoxShape.circle),
      child: Icon(Icons.check, size: size * 0.62, color: Colors.white),
    );
  }
}
