import 'package:flutter/material.dart';

import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../../../core/utils/date_labels.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../domain/training_program.dart';

/// One weekday of the week being written: the day's name, and the session that
/// sits on it or the rest day it is.
class ProgramDayRow extends StatelessWidget {
  const ProgramDayRow({
    super.key,
    required this.weekday,
    required this.day,
    required this.onTap,
  });

  final int weekday;
  final ProgramDay day;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final isRest = day.isRest;
    final label = isRest
        ? l.restDay
        : (day.label?.trim().isNotEmpty == true
            ? day.label!
            : (day.workoutTitle ?? l.restDay));
    return Padding(
      key: ValueKey<String>('day-$weekday'),
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          SizedBox(
            // Wide enough for "اتنين" and "خميس" whole; the day names are
            // words, not the three-letter stumps this used to fit.
            width: 58,
            child: ScriptText(DateLabels.weekday(l, weekday),
                style: AppTypography.label
                    .copyWith(fontSize: 12.5, color: AppColors.textSecondary)),
          ),
          Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onTap,
              child: Container(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                decoration: BoxDecoration(
                  color:
                      isRest ? AppColors.surfaceDeep : const Color(0x1AE6171F),
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(
                    color:
                        isRest ? AppColors.hairline : const Color(0x55E6171F),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      isRest
                          ? Icons.bedtime_outlined
                          : Icons.fitness_center_rounded,
                      size: 14,
                      color: isRest ? AppColors.textDim : AppColors.red,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ScriptText(label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.label.copyWith(
                            fontSize: 12.5,
                            color: isRest ? AppColors.textDim : Colors.white,
                          )),
                    ),
                    const Icon(Icons.expand_more,
                        size: 16, color: AppColors.textDim),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
