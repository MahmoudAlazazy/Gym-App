import 'package:flutter/material.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

/// Shown wherever a screen cannot actually save. No screen may imply a save
/// that did not happen: in demo mode the badge says so plainly.
class DemoBadge extends StatelessWidget {
  const DemoBadge({super.key, this.text});

  /// Null means the badge says what it always says, in the app's language.
  final String? text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: const Color(0x1AFFC53D),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: const Color(0x66FFC53D)),
      ),
      child: Text(text ?? AppLocalizations.of(context).demoBadge,
          style: AppTypography.label.copyWith(
              fontSize: 9.5, letterSpacing: 0.6, color: AppColors.gold)),
    );
  }
}
