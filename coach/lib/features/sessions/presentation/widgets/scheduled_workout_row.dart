import 'package:flutter/material.dart';

import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../domain/coach_session.dart';

/// The workout a scheduled session points at: its name and how much of it there
/// is, or the line that says there is nothing to point at yet.
class ScheduledWorkoutRow extends StatelessWidget {
  const ScheduledWorkoutRow({
    super.key,
    required this.workout,
    required this.hasWorkouts,
  });

  final CoachSession? workout;
  final bool hasWorkouts;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final workout = this.workout;
    return Row(
      children: [
        Container(
          width: 34,
          height: 34,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: AppColors.surfaceRaised,
            borderRadius: BorderRadius.circular(10),
          ),
          child:
              const Icon(Icons.fitness_center, size: 17, color: AppColors.red),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ScriptText(
                workout?.title ??
                    (hasWorkouts ? l.schedulePickWorkout : l.scheduleNoWorkouts),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.label.copyWith(
                  fontSize: 13.5,
                  color:
                      workout == null ? AppColors.textDim : AppColors.textPrimary,
                ),
              ),
              if (workout != null) ...[
                const SizedBox(height: 2),
                ScriptText(
                  l.exerciseCount(workout.exerciseCount),
                  style: AppTypography.caption.copyWith(fontSize: 10.5),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
