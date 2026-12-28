import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/network_photo.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../../../l10n/generated/app_localizations.dart';

/// The meal's picture, or the card that asks for one.
///
/// The card is as wide as the screen and 104 tall, so that is the most the
/// screen can show: decoding the camera's own resolution holds ~48 MB of pixels
/// for one preview.
class MealPhotoCard extends StatelessWidget {
  const MealPhotoCard({
    super.key,
    required this.bytes,
    required this.url,
    required this.onTap,
  });

  final Uint8List? bytes;
  final String? url;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final decodeWidth = (MediaQuery.of(context).size.width *
            MediaQuery.of(context).devicePixelRatio)
        .round();
    final hasPhoto = bytes != null || url != null;
    final rtl = Directionality.of(context) == TextDirection.rtl;

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        height: 104,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.hairline),
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (bytes != null)
              Image.memory(bytes!, fit: BoxFit.cover, cacheWidth: decodeWidth)
            else if (url != null)
              NetworkPhoto(
                  url: url!,
                  fit: BoxFit.cover,
                  decodeWidth: decodeWidth,
                  placeholder: const ColoredBox(color: AppColors.surfaceDeep),
                  fallback: const ColoredBox(color: AppColors.surfaceDeep))
            else
              // A plate of food, faded into the card, so the row reads as "here
              // is where the picture goes" before he has taken one.
              PositionedDirectional(
                end: 0,
                top: 0,
                bottom: 0,
                width: 112,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.asset('assets/images/meal_dish.jpg',
                        fit: BoxFit.cover,
                        cacheWidth:
                            (150 * MediaQuery.of(context).devicePixelRatio)
                                .round()),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: AlignmentDirectional.centerStart,
                          end: AlignmentDirectional.centerEnd,
                          colors: [
                            AppColors.surface,
                            AppColors.surface.withValues(alpha: 0.15),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            Padding(
              padding: const EdgeInsetsDirectional.only(start: 12, end: 54),
              child: Row(
                children: [
                  Container(
                    width: 50,
                    height: 50,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: const Color(0x1AE6171F),
                      border: Border.all(color: AppColors.red, width: 1.6),
                    ),
                    child: const Icon(Icons.photo_camera_rounded,
                        size: 22, color: Colors.white),
                  ),
                  const SizedBox(width: 12),
                  Container(
                    width: 1,
                    height: 44,
                    color: AppColors.hairlineStrong,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ScriptText(hasPhoto ? l.changePhoto : l.addPhoto,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.sectionTitle.copyWith(
                                fontSize: 14, fontWeight: FontWeight.w700)),
                        const SizedBox(height: 3),
                        ScriptText(l.photoHint,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.caption.copyWith(
                                fontSize: 9, color: AppColors.textDim)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  Icon(
                      rtl
                          ? Icons.chevron_left_rounded
                          : Icons.chevron_right_rounded,
                      size: 18,
                      color: AppColors.textSecondary,
                      textDirection: TextDirection.ltr),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
