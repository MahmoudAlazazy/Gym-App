import 'package:flutter/material.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../domain/entities/meal_entry.dart';
import '../meal_slots.dart';

/// One meal-type chip: breakfast, lunch or dinner, red when it is the one the
/// draft is being written for.
class MealSlotChip extends StatelessWidget {
  const MealSlotChip({
    super.key,
    required this.t,
    required this.slot,
    required this.active,
    required this.onTap,
  });

  final AppLocalizations t;
  final MealSlot slot;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: active ? AppColors.red : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
              color: active ? AppColors.red : AppColors.hairlineStrong),
        ),
        child: Text(mealSlotName(t, slot),
            style: AppTypography.bodyText.copyWith(
                fontSize: 13.5,
                color: active ? Colors.white : AppColors.textSecondary)),
      ),
    );
  }
}
