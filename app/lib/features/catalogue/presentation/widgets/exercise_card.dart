import 'package:flutter/material.dart';

import '../../../../core/ui/widgets/remote_photo.dart';

import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../domain/entities/catalogue_exercise.dart';
import '../exercise_terms.dart' show bodyPartName, equipmentName;

/// One exercise as a card: the still, the name over two lines, and the two
/// words that say what it is.
///
/// The picture is drawn at its own size and never blown up: the catalogue's
/// stills are small, and a stretched one reads as a mistake.
class ExerciseCard extends StatelessWidget {
  const ExerciseCard({
    super.key,
    required this.exercise,
    this.onTap,
    this.arabic = false,
    this.saved = false,
    this.picked = false,
    this.onToggleSaved,
  });

  final CatalogueExercise exercise;
  final VoidCallback? onTap;
  final bool arabic;

  /// Whether this exercise is in his saved list, and the way to change it.
  /// With no [onToggleSaved] the heart is not drawn at all.
  final bool saved;
  final VoidCallback? onToggleSaved;

  /// Whether this card is ticked in a picking flow (the workout's add-exercises
  /// sheet). The same red border and the same tick the picker used before it
  /// became this grid; nothing new is drawn.
  final bool picked;

  /// The tallest the picture is allowed to be drawn, which is the still's own
  /// size. Anything larger would be an upscale.
  static const double stillSize = 150;

  @override
  Widget build(BuildContext context) {
    final e = exercise;
    final card = Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
              color: picked ? AppColors.red : AppColors.hairline,
              width: picked ? 1.4 : 1),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // A card with no still keeps no picture box: reserving one left a
            // tall blank area above the name. The words take the card instead,
            // the name at the top and the two tags at the foot of it.
            if (e.mediaUrl != null)
              SizedBox(
                height: stillSize,
                width: double.infinity,
                child: Stack(
                  children: [
                    Positioned.fill(child: _still(e)),
                    if (onToggleSaved != null)
                      Positioned(
                        top: 6,
                        left: 6,
                        child: GestureDetector(
                          onTap: onToggleSaved,
                          child: Container(
                            width: 26,
                            height: 26,
                            decoration: BoxDecoration(
                              color: Colors.black54,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Icon(
                              saved
                                  ? Icons.favorite_rounded
                                  : Icons.favorite_border_rounded,
                              size: 15,
                              color: saved ? AppColors.red : Colors.white,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.start,
                  children: [
                    ScriptText(
                      arabic ? (e.nameAr ?? e.name) : e.name,
                      maxLines: 2,
                      style: AppTypography.label
                          .copyWith(fontSize: 12, height: 1.25),
                    ),
                    // No picture, no dead space: the tags sit at the bottom of
                    // the card instead of under a gap. With a picture they stay
                    // right under the name, where they have always been.
                    if (e.mediaUrl == null) const Spacer() else const SizedBox(height: 6),
                    Row(
                      children: [
                        _tag(
                            bodyPartName(
                                AppLocalizations.of(context), e.bodyPart),
                            accent: true),
                        const SizedBox(width: 6),
                        Expanded(
                          child: _tag(
                              equipmentName(
                                  AppLocalizations.of(context), e.equipment),
                              accent: false),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    return GestureDetector(
      onTap: onTap,
      child: picked
          ? Stack(
              children: [
                card,
                // The tick sits in the same corner the heart uses, in the
                // picker's own red.
                Positioned(
                  top: 6,
                  left: 6,
                  child: Container(
                    width: 26,
                    height: 26,
                    decoration: BoxDecoration(
                      color: Colors.black54,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.check_circle_rounded,
                        size: 15, color: AppColors.red),
                  ),
                ),
              ],
            )
          : card,
    );
  }

  Widget _tag(String text, {required bool accent}) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
        decoration: BoxDecoration(
          color: accent ? const Color(0x29E6171F) : AppColors.surfaceAlt,
          borderRadius: BorderRadius.circular(6),
        ),
        child: ScriptText(text,
            maxLines: 1,
            style: AppTypography.caption.copyWith(
                fontSize: 9.5,
                color: accent ? AppColors.red : AppColors.textMuted)),
      );

  Widget _still(CatalogueExercise e) {
    final url = e.mediaUrl;
    if (url == null) {
      return Container(
        color: AppColors.surfaceAlt,
        alignment: Alignment.center,
        child: const Icon(Icons.fitness_center_rounded,
            size: 22, color: AppColors.textDim),
      );
    }
    return ColoredBox(
      color: AppColors.surfaceAlt,
      child: RemotePhoto(
        url,
        fit: BoxFit.contain,
        filterQuality: FilterQuality.medium,
        errorWidget: const Icon(Icons.fitness_center_rounded,
            size: 22, color: AppColors.textDim),
      ),
    );
  }
}
