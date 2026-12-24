import 'package:flutter/material.dart';

import '../../../../core/ui/widgets/remote_photo.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/forward_arrow.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../domain/entities/catalogue_exercise.dart';
import '../exercise_terms.dart' show bodyPartName, equipmentName, muscleName;

/// One exercise as a list row: its still, its name, and the three words that
/// tell him what it is. The catalogue list and the grouped "all exercises" page
/// draw the same row, so a change to it lands in both.
class ExerciseRow extends StatelessWidget {
  const ExerciseRow({
    super.key,
    required this.exercise,
    this.onTap,
    this.showBodyPart = true,
    this.saved = false,
    this.onToggleSaved,
  });

  final CatalogueExercise exercise;
  final VoidCallback? onTap;

  /// False where the page already groups or filters by body part, so the row
  /// does not say the same word twice.
  final bool showBodyPart;

  /// Whether this exercise is in his saved list, and the way to change that.
  /// With no [onToggleSaved] the heart is not drawn at all.
  final bool saved;
  final VoidCallback? onToggleSaved;

  @override
  Widget build(BuildContext context) {
    final arabic = Localizations.localeOf(context).languageCode == 'ar';
    final l = AppLocalizations.of(context);
    final e = exercise;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 11, 12, 11),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.hairline),
        ),
        child: Row(
          children: [
            _still(e),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ScriptText(e.displayName(arabic: arabic),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.title.copyWith(fontSize: 15)),
                  const SizedBox(height: 5),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      // A row in an Arabic page says nothing in English: when the
                      // catalogue carries no Arabic for a value, the code is
                      // translated here rather than printed as it came.
                      if (e.targetMuscleFor(arabic: arabic) != null)
                        _tag(muscleName(
                            l, e.targetMuscleFor(arabic: arabic)!,
                            arabic: arabic)),
                      _tag(arabic
                          ? equipmentName(l, e.equipment)
                          : e.equipmentFor(arabic: false)),
                      if (showBodyPart)
                        _tag(arabic
                            ? bodyPartName(l, e.bodyPart)
                            : e.bodyPartFor(arabic: false)),
                    ],
                  ),
                ],
              ),
            ),
            if (onToggleSaved != null)
              GestureDetector(
                onTap: onToggleSaved,
                behavior: HitTestBehavior.opaque,
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                  child: Icon(
                    saved ? Icons.star_rounded : Icons.star_border_rounded,
                    size: 22,
                    color: saved ? AppColors.red : AppColors.textDim,
                  ),
                ),
              ),
            const DrillChevron(size: 18, color: AppColors.textDim),
          ],
        ),
      ),
    );
  }

  Widget _still(CatalogueExercise e) {
    final url = e.mediaUrl;
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: Container(
        width: 52,
        height: 52,
        color: AppColors.surfaceAlt,
        child: url == null
            ? const Icon(Icons.fitness_center_rounded,
                size: 20, color: AppColors.textDim)
            : RemotePhoto(
                url,
                fit: BoxFit.cover,
                errorWidget: const Icon(
                    Icons.fitness_center_rounded,
                    size: 20,
                    color: AppColors.textDim),
              ),
      ),
    );
  }

  Widget _tag(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
      decoration: BoxDecoration(
        color: AppColors.surfaceAlt,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: AppColors.hairline),
      ),
      child: Text(text,
          style: AppTypography.caption
              .copyWith(fontSize: 10.5, color: AppColors.textSecondary)),
    );
  }
}
