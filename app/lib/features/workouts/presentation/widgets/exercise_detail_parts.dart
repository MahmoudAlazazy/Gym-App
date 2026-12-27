import 'package:flutter/material.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';

/// The small pieces around the exercise page: the bar that adds the exercise to
/// a session, the two buttons that move the rest, and a tag like "Chest".
///
/// They were private methods on the screen. Same pixels, moved out.

/// The bar at the bottom of the reference page: one red button.
class AddToSessionBar extends StatelessWidget {
  const AddToSessionBar({super.key, required this.l, this.onAdd});

  final AppLocalizations l;
  final VoidCallback? onAdd;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
      decoration: const BoxDecoration(
        color: AppColors.background,
        border: Border(top: BorderSide(color: AppColors.hairline)),
      ),
      child: SizedBox(
        height: 48,
        width: double.infinity,
        child: FilledButton.icon(
          onPressed: onAdd,
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.red,
            foregroundColor: Colors.white,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
          icon: const Icon(Icons.add_rounded, size: 20),
          label: Text(l.addToSession,
              style: AppTypography.label.copyWith(fontSize: 14)),
        ),
      ),
    );
  }
}

/// One of the two buttons that move the rest by a quarter of a minute.
class RestAdjustButton extends StatelessWidget {
  const RestAdjustButton({super.key, required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
        decoration: BoxDecoration(
          color: AppColors.surfaceRaised,
          borderRadius: BorderRadius.circular(7),
        ),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Text(label, style: AppTypography.label.copyWith(fontSize: 11)),
        ),
      ),
    );
  }
}

/// A quiet tag: the body part, the equipment.
class ExerciseTag extends StatelessWidget {
  const ExerciseTag(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.hairline),
      ),
      child: Text(text, style: AppTypography.subtitle.copyWith(fontSize: 12)),
    );
  }
}
