import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/network_photo.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../../../l10n/generated/app_localizations.dart';

/// The meal's picture, or the card that asks for one.
///
/// The card is as wide as the screen and 168 tall, so that is the most the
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
    final decodeWidth =
        (MediaQuery.of(context).size.width * MediaQuery.of(context).devicePixelRatio)
            .round();
    final hasPhoto = bytes != null || url != null;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        height: 168,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(18),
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
                  // A picture that will not load leaves the card that asks for
                  // one: the framework's red X and its English error line are
                  // not something a coach should ever be shown.
                  fallback: const ColoredBox(
                    color: AppColors.surfaceDeep,
                    child: Center(
                      child: Icon(Icons.add_a_photo_outlined,
                          size: 30, color: AppColors.textDim),
                    ),
                  ))
            else
              const ColoredBox(
                color: AppColors.surfaceDeep,
                child: Center(
                  child: Icon(Icons.add_a_photo_outlined,
                      size: 30, color: AppColors.textDim),
                ),
              ),
            Positioned(
              left: 12,
              bottom: 12,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                decoration: BoxDecoration(
                  color: const Color(0xCC050505),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.hairlineStrong),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.photo_camera_outlined,
                        size: 14, color: Colors.white),
                    const SizedBox(width: 7),
                    ScriptText(
                      hasPhoto ? l.changePhoto : l.addPhoto,
                      style: AppTypography.label.copyWith(fontSize: 11.5),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
