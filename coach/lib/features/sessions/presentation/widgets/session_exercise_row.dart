import 'package:flutter/material.dart';

import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../domain/coach_session.dart';

/// 40 rather than 40.0, and 42.5 kept as it is: the coach writes kilos the way
/// the gym does.
String weightLabel(double kg) =>
    kg == kg.roundToDouble() ? '${kg.round()} $_kg' : '${kg.toStringAsFixed(1)} $_kg';

const String _kg = 'كجم';

/// One exercise line in the session being written: its name, the sets and reps
/// the client will read, and the two buttons that change or drop it.
class SessionExerciseRow extends StatelessWidget {
  const SessionExerciseRow({
    super.key,
    required this.exercise,
    required this.index,
    required this.isLast,
    required this.onEdit,
    required this.onRemove,
  });

  final SessionExercise exercise;
  final int index;
  final bool isLast;
  final VoidCallback onEdit;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Padding(
      padding: EdgeInsets.only(bottom: isLast ? 0 : 8),
      child: Row(
        children: [
          Container(
            width: 26,
            height: 26,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.surfaceRaised,
              borderRadius: BorderRadius.circular(8),
            ),
            child: ScriptText('${index + 1}',
                style: AppTypography.caption.copyWith(fontSize: 11)),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ScriptText(exercise.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.label.copyWith(fontSize: 13.5)),
                const SizedBox(height: 2),
                ScriptText(
                  // The line the client will read: sets, reps, the weight on the
                  // bar, then the rest.
                  exercise.targetWeightKg == null
                      ? '${exercise.sets} × ${exercise.reps} · '
                          '${l.restSecondsShort(exercise.restSeconds)}'
                      : '${exercise.sets} × ${exercise.reps} · '
                          '${weightLabel(exercise.targetWeightKg!)} · '
                          '${l.restSecondsShort(exercise.restSeconds)}',
                  style: AppTypography.caption.copyWith(fontSize: 10.5),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: onEdit,
            icon: const Icon(Icons.edit_outlined,
                size: 16, color: AppColors.textDim),
            visualDensity: VisualDensity.compact,
          ),
          IconButton(
            onPressed: onRemove,
            icon: const Icon(Icons.close_rounded,
                size: 16, color: AppColors.textDim),
            visualDensity: VisualDensity.compact,
          ),
        ],
      ),
    );
  }
}
