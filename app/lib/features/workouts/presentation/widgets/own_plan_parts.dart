import 'package:flutter/material.dart';

import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';

class PlanFactChip extends StatelessWidget {
  const PlanFactChip(this.label, this.value, {super.key});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: AppColors.surfaceAlt,
          borderRadius: BorderRadius.circular(9),
          border: Border.all(color: AppColors.hairline),
        ),
        child: Row(
          children: [
            Text(label,
                style: AppTypography.caption
                    .copyWith(fontSize: 11, color: AppColors.textDim)),
            const SizedBox(width: 6),
            Text(value, style: AppTypography.title.copyWith(fontSize: 15)),
          ],
        ),
      );
}

class PlanStepButton extends StatelessWidget {
  const PlanStepButton(this.icon, this.onTap, {super.key});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          width: 32,
          height: 30,
          decoration: BoxDecoration(
            color: AppColors.surfaceCard,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, size: 16, color: Colors.white),
        ),
      );
}
