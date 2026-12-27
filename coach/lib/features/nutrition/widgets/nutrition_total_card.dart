import 'package:flutter/material.dart';

import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../nutrition_plan.dart';
import '../nutrition_math.dart';

/// Today's numbers: the calories on the line, and the split between the three
/// macros underneath them.
class NutritionTotalCard extends StatelessWidget {
  const NutritionTotalCard({super.key, required this.plan});

  final NutritionPlan plan;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final proteinKcal = plan.protein * 4;
    final carbsKcal = plan.carbs * 4;
    final fatKcal = plan.fat * 9;
    final macroTotal = proteinKcal + carbsKcal + fatKcal;
    double share(double part) => macroTotal <= 0 ? 0 : part / macroTotal;

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l.nutToday,
                        style: AppTypography.caption.copyWith(
                            fontSize: 9,
                            letterSpacing: .6,
                            color: AppColors.textDim)),
                    const SizedBox(height: 3),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text('${round1(plan.kcal)}',
                            style: AppTypography.title
                                .copyWith(fontSize: 26, height: 1.05)),
                        const SizedBox(width: 4),
                        Text(l.nutKcal,
                            style: AppTypography.caption.copyWith(
                                fontSize: 11,
                                color: AppColors.textSecondary)),
                      ],
                    ),
                  ],
                ),
              ),
              Text(
                '${l.nutProtein} ${round1(plan.protein)} · ${l.nutCarbs} ${round1(plan.carbs)} · '
                '${l.nutFat} ${round1(plan.fat)} ${l.nutGramShort}',
                style: AppTypography.caption
                    .copyWith(fontSize: 9.5, color: AppColors.textMuted),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: Row(
              children: [
                Expanded(
                    flex: (share(proteinKcal) * 1000).round().clamp(0, 1000),
                    child: const _Bar(AppColors.red)),
                Expanded(
                    flex: (share(carbsKcal) * 1000).round().clamp(0, 1000),
                    child: const _Bar(Color(0xFF7A0C11))),
                Expanded(
                    flex: (share(fatKcal) * 1000).round().clamp(0, 1000),
                    child: const _Bar(Color(0xFF3A3A3D))),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                  child: Text('${l.nutProtein} ${round1(proteinKcal)}',
                      style: _barLabel())),
              Expanded(
                child: Text('${l.nutCarbs} ${round1(carbsKcal)}',
                    textAlign: TextAlign.center, style: _barLabel()),
              ),
              Expanded(
                child: Text('${l.nutFat} ${round1(fatKcal)}',
                    textAlign: TextAlign.end, style: _barLabel()),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar(this.color);

  final Color color;

  @override
  Widget build(BuildContext context) => Container(height: 7, color: color);
}

TextStyle _barLabel() =>
    AppTypography.caption.copyWith(fontSize: 9.5, color: AppColors.textDim);
