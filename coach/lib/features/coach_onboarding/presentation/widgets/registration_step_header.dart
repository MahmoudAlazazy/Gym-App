import 'package:flutter/material.dart';

import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';

/// The numbered steps at the top of the form, joined by the line that shows how
/// far along the coach is.
class RegistrationStepHeader extends StatelessWidget {
  const RegistrationStepHeader({required this.step, required this.labels});

  final int step;
  final List<String> labels;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < labels.length; i++) ...[
          if (i > 0)
            Expanded(
              // The connector reaches both circles: the row is laid out from
              // the top, so its offset is half the circle's height.
              child: Padding(
                padding: const EdgeInsets.only(top: 17, left: 2, right: 2),
                child: Container(
                  height: 2.5,
                  color: step >= i ? AppColors.red : AppColors.lineSoft,
                ),
              ),
            ),
          Column(
            children: [
              Container(
                width: 36,
                height: 36,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: step == i ? AppColors.red : AppColors.surfaceDeep,
                  shape: BoxShape.circle,
                  border: Border.all(
                      width: 1.4,
                      color: step == i
                          ? AppColors.red
                          : step > i
                              ? AppColors.red.withValues(alpha: 0.65)
                              : AppColors.textSecondary.withValues(alpha: 0.45)),
                ),
                child: step > i
                    ? const Icon(Icons.check, size: 17, color: Colors.white)
                    : Text('${i + 1}',
                        style: AppTypography.caption.copyWith(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: step == i ? Colors.white : AppColors.textPrimary)),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: 96,
                child: Text(labels[i],
                    maxLines: 2,
                    textAlign: TextAlign.center,
                    style: AppTypography.caption.copyWith(
                        fontSize: 12,
                        height: 1.15,
                        fontWeight: step == i ? FontWeight.w700 : FontWeight.w500,
                        color: step == i ? AppColors.textPrimary : AppColors.textSecondary)),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

/// The country list, on the same frosted panel as the date picker so the two
/// pickers read as one system.
