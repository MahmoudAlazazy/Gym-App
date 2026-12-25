import 'package:flutter/material.dart';

import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../domain/program_draft.dart';
import 'catalogue_picker.dart';

/// One day of the program being written: its name, how many exercises it has,
/// and the chips that open, add or drop them.
class NewProgramDayCard extends StatelessWidget {
  const NewProgramDayCard({
    super.key,
    required this.index,
    required this.day,
    required this.onRename,
    required this.onEditExercise,
    required this.onRemoveExercise,
    required this.onPickExercises,
  });

  final int index;
  final DayDraft day;
  final void Function(String value) onRename;
  final void Function(int exerciseIndex) onEditExercise;
  final void Function(int exerciseIndex) onRemoveExercise;
  final VoidCallback onPickExercises;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 11, 12, 12),
      decoration: BoxDecoration(
        color: const Color(0xFF111111),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0x17FFFFFF)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(l.newProgramDay(index + 1),
                  style: AppTypography.title.copyWith(fontSize: 12.5)),
              const SizedBox(width: 8),
              Expanded(
                child: TextFormField(
                  initialValue: day.name,
                  onChanged: onRename,
                  textInputAction: TextInputAction.next,
                  style: AppTypography.caption
                      .copyWith(fontSize: 11.5, color: AppColors.textSecondary),
                  decoration: InputDecoration(
                    isDense: true,
                    hintText: l.newProgramDayNameHint,
                    hintStyle: AppTypography.caption
                        .copyWith(fontSize: 11.5, color: AppColors.textDim),
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: day.exercises.isEmpty
                      ? const Color(0xFF181818)
                      : const Color(0x22E6171F),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: day.exercises.isEmpty
                        ? const Color(0x1FFFFFFF)
                        : const Color(0x4DE6171F),
                  ),
                ),
                child: Text(
                  l.programExercisesCount(day.exercises.length),
                  style: AppTypography.caption.copyWith(
                    fontSize: 9,
                    color: day.exercises.isEmpty
                        ? AppColors.textMuted
                        : const Color(0xFFFF5A60),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              for (var e = 0; e < day.exercises.length; e++)
                GestureDetector(
                  onTap: () => onEditExercise(e),
                  onLongPress: () => onRemoveExercise(e),
                  behavior: HitTestBehavior.opaque,
                  child: CatalogueThumb(
                      path: day.exercises[e].exercise.mediaPath, size: 40),
                ),
              GestureDetector(
                onTap: onPickExercises,
                behavior: HitTestBehavior.opaque,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(9),
                        border: Border.all(color: const Color(0x33FFFFFF)),
                      ),
                      child: const Icon(Icons.add_rounded,
                          size: 14, color: AppColors.textMuted),
                    ),
                    const SizedBox(width: 6),
                    Text(l.newProgramAddExercise,
                        style: AppTypography.caption
                            .copyWith(fontSize: 9.5, color: AppColors.textDim)),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
