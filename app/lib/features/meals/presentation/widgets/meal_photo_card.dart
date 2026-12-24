import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';

/// The photo card at the top of the check-in: the picture he took, or an empty
/// frame that says what to do, with Retake and the camera button on it.
class MealPhotoCard extends StatelessWidget {
  const MealPhotoCard({
    super.key,
    required this.t,
    required this.bytes,
    required this.onPick,
  });

  final AppLocalizations t;
  final Uint8List? bytes;
  final VoidCallback onPick;

  @override
  Widget build(BuildContext context) {
    final photo = bytes;
    // A short phone gets a shorter card, so the fields below it still fit on
    // screen instead of ending under the send button.
    final short = MediaQuery.of(context).size.height < 780;
    return Container(
      height: short ? 148 : 232,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.hairlineStrong),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (photo != null)
              Image.memory(photo, fit: BoxFit.cover)
            else
              ColoredBox(
                color: AppColors.surfaceAlt,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // On a short card the illustration would sit half behind the
                    // photo pill, so the card carries the pill alone rather than
                    // a glyph that looks broken.
                    if (!short) ...[
                      const Icon(Icons.restaurant_outlined,
                          size: 30, color: AppColors.textDim),
                      const SizedBox(height: 8),
                      Text(t.addPhotoPrompt,
                          style: AppTypography.subtitle.copyWith(fontSize: 13)),
                    ],
                  ],
                ),
              ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 14,
              child: Center(
                child: GestureDetector(
                  onTap: onPick,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
                    decoration: BoxDecoration(
                      color: const Color(0xD91C1C1C),
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: AppColors.hairlineStrong),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.photo_camera_outlined,
                            size: 16, color: Colors.white),
                        const SizedBox(width: 7),
                        Text(photo == null ? t.addPhoto : t.retake,
                            style: AppTypography.label.copyWith(fontSize: 13)),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              right: 12,
              bottom: 10,
              child: GestureDetector(
                onTap: onPick,
                child: Container(
                  width: 46,
                  height: 46,
                  decoration: const BoxDecoration(
                      color: AppColors.red, shape: BoxShape.circle),
                  child: const Icon(Icons.photo_camera,
                      size: 22, color: Colors.white),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
