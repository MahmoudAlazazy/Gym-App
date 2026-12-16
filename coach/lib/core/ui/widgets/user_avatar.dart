import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

/// A person's photo, or his initials when there is none.
///
/// Two rules, both learned from what the screens did before: a person with no
/// photo gets a deliberate circle with his initial, never a grey block; and a
/// photo is decoded at the size it is drawn, so a list of avatars does not
/// decode a full resolution image per row. Flutter's image cache keys on the
/// URL, and the URL carries a version, so an unchanged photo is fetched once and
/// a replaced one is fetched again.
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
  /// Every avatar therefore shows the name's initial, the same circle the
  /// memberships screen has always drawn. Flip this to true in one place when
  /// that decision lands; nothing else has to change.
  static bool photosEnabled = false;

  final String? name;
  final String? photoUrl;
  final double size;
  final VoidCallback? onTap;

  /// A small camera mark on the corner, so changing the photo reads as an
  /// action he can take rather than decoration.
  final bool showChangeBadge;

  /// The letter in the circle. Null when there is no name at all.
  static String? initialOf(String? name) {
    final trimmed = name?.trim();
    if (trimmed == null || trimmed.isEmpty) return null;
    return trimmed.characters.first.toUpperCase();
  }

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
          ? _initials()
          : Image.network(
              url,
              width: size,
              height: size,
              fit: BoxFit.cover,
              // Decoded at the drawn size, not at the size it was uploaded.
              cacheWidth: (size * MediaQuery.of(context).devicePixelRatio).round(),
              // A photo that fails to load is the same case as no photo.
              errorBuilder: (_, __, ___) => _initials(),
              loadingBuilder: (context, child, progress) =>
                  progress == null ? child : _initials(),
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

  Widget _initials() {
    final initial = initialOf(name);
    return initial == null
        ? Icon(Icons.person_outline, size: size * 0.5, color: AppColors.textDim)
        : Text(
            initial,
            style: AppTypography.title.copyWith(
              fontSize: size * 0.38,
              color: Colors.white,
            ),
          );
  }
}
