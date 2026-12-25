import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';

import '../theme/app_colors.dart';

/// A person's photo, or a neutral silhouette when there is none.
///
/// Two rules, both learned from what the screens did before: a person with no
/// photo gets a deliberate circle with a person mark in it, never a grey block
/// and never a letter standing in for a face; and a photo is decoded at the size
/// it is drawn, so a list of avatars does not decode a full resolution image per
/// row. Flutter's image cache keys on the URL, and the URL carries a version, so
/// an unchanged photo is fetched once and a replaced one is fetched again.
class UserAvatar extends StatelessWidget {
  const UserAvatar({
    super.key,
    required this.name,
    this.photoUrl,
    this.size = 44,
    this.onTap,
    this.showChangeBadge = false,
  });

  /// Photos are off until the owner decides how coach and client photos work.
  /// Every avatar therefore draws the same neutral circle. Flip this to true in
  /// one place when that decision lands; nothing else has to change.
  static bool photosEnabled = false;

  final String? name;
  final String? photoUrl;
  final double size;
  final VoidCallback? onTap;

  /// A small camera mark on the corner, so changing the photo reads as an
  /// action he can take rather than decoration.
  final bool showChangeBadge;

  @override
  Widget build(BuildContext context) {
    final url = photosEnabled ? photoUrl : null;
    final badge = showChangeBadge ? size * 0.34 : 0.0;
    final circle = Container(
      width: size,
      height: size,
      decoration:
          const BoxDecoration(color: AppColors.surfaceRaised, shape: BoxShape.circle),
      clipBehavior: Clip.antiAlias,
      alignment: Alignment.center,
      child: url == null || url.isEmpty
          ? _placeholder()
          : CachedNetworkImage(
              imageUrl: url,
              width: size,
              height: size,
              fit: BoxFit.cover,
              // Decoded at the drawn size, not at the size it was uploaded, and
              // kept on the phone so a rebuild does not fetch it again.
              memCacheWidth: (size * MediaQuery.of(context).devicePixelRatio).round(),
              placeholder: (_, __) => _placeholder(),
              // A photo that fails to load is the same case as no photo.
              errorWidget: (_, __, ___) => _placeholder(),
            ),
    );
    final content = badge == 0
        ? circle
        : Stack(
            clipBehavior: Clip.none,
            children: [
              circle,
              Positioned(
                right: -2,
                bottom: -2,
                child: Container(
                  width: badge,
                  height: badge,
                  decoration: BoxDecoration(
                    color: AppColors.red,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.background, width: 1.5),
                  ),
                  child: Icon(Icons.photo_camera_outlined,
                      size: badge * 0.58, color: Colors.white),
                ),
              ),
            ],
          );
    if (onTap == null) return content;
    return GestureDetector(onTap: onTap, behavior: HitTestBehavior.opaque, child: content);
  }

  /// The face that stands in for a photo: one person mark, drawn at the size of
  /// the circle. A name is never drawn as a letter here.
  Widget _placeholder() =>
      Icon(Icons.person_outline, size: size * 0.52, color: AppColors.textDim);
}
