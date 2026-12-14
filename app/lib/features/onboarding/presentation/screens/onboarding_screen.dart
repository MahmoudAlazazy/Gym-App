import 'package:flutter/material.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';
import '../../../../core/ui/navigation/app_routes.dart';
import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/primary_button.dart';

/// Reference: "PICK YOUR COACH". Photo, two line headline with the second
/// line in red, short red rule, subline, three dots, red NEXT pill.
class OnboardingScreen extends StatelessWidget {
  const OnboardingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            'assets/images/onboard_back.jpg',
            fit: BoxFit.cover,
            alignment: const Alignment(0, -0.25),
          ),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xCC000000), Color(0x00000000), AppColors.scrimStrong, AppColors.background],
                stops: [0, 0.28, 0.62, 0.82],
              ),
            ),
          ),
          Positioned(
            top: 8,
            right: 22,
            child: Text(AppLocalizations.of(context).skip, style: AppTypography.label.copyWith(fontSize: 16, fontWeight: FontWeight.w600)),
          ),
          Positioned(
            left: 22,
            right: 22,
            bottom: 120,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(AppLocalizations.of(context).pickYour, style: AppTypography.heroTitle),
                Text(AppLocalizations.of(context).coachWord, style: AppTypography.heroTitle.copyWith(color: AppColors.red)),
                const SizedBox(height: 14),
                Container(width: 62, height: 3, color: AppColors.red),
                const SizedBox(height: 16),
                SizedBox(
                  width: 250,
                  child: Text(
                    'Real coaches, real plans,\nreal progress',
                    style: AppTypography.subtitle.copyWith(fontSize: 16.5, height: 1.35, color: const Color(0xFFE9E9E9)),
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 78,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _dot(AppColors.red),
                const SizedBox(width: 9),
                _dot(AppColors.borderSoft),
                const SizedBox(width: 9),
                _dot(AppColors.borderSoft),
              ],
            ),
          ),
          Positioned(
            left: 22,
            right: 22,
            bottom: 24,
            child: PrimaryButton(
              label: AppLocalizations.of(context).nextCaps,
              height: 56,
              radius: 28,
              icon: const Icon(Icons.arrow_forward, color: Colors.white, size: 22),
              onPressed: () => Navigator.of(context).pushReplacementNamed(AppRoutes.chooseAccountType),
            ),
          ),
        ],
      ),
    );
  }

  static Widget _dot(Color color) => Container(
        width: 9,
        height: 9,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      );
}
