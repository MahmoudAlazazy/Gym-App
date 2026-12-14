import 'package:flutter/material.dart';

import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/auth_surface.dart';
import '../../../../core/ui/widgets/brand_mark.dart';
import '../../../../l10n/generated/app_localizations.dart';

/// The first frame: the brand on black, while the stored session is read.
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Full bleed, held to the right of the frame so the rack and the red
          // light stay in shot at any screen height.
          Image.asset('assets/images/auth_bg.jpg',
              fit: BoxFit.cover, alignment: Alignment.centerRight),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0x99050505), Color(0xC6050505), Color(0xE6050505)],
                stops: [0.0, 0.45, 0.8],
              ),
            ),
          ),
          AuthSafeArea(
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const BrandMark(size: 92),
                  const SizedBox(height: 22),
                  Text('FIT CLUB',
                      style: AppTypography.heroTitle.copyWith(fontSize: 42, height: 0.95)),
                  const SizedBox(height: 8),
                  Container(width: 34, height: 3, color: AppColors.red),
                  const SizedBox(height: 14),
                  Text(l.appTitle,
                      style: AppTypography.caption.copyWith(
                          fontSize: 12, letterSpacing: 2.4, color: AppColors.textSecondary)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
