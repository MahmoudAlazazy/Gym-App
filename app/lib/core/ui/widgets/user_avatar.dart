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
    this.image,
    this.size = 44,
    this.onTap,
    this.showChangeBadge = false,
  });

  final String? name;
  final String? photoUrl;

  /// A picture that is not fetched by URL, such as the artwork bundled for a
  /// coach who has no photo of his own. Takes precedence over [photoUrl].
  final ImageProvider? image;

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
    final url = photoUrl;
    final provider =
        image ?? (url == null || url.isEmpty ? null : NetworkImage(url));
    final badge = showChangeBadge ? size * 0.34 : 0.0;
    final circle = Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(
          color: AppColors.surfaceRaised, shape: BoxShape.circle),
      clipBehavior: Clip.antiAlias,
      alignment: Alignment.center,
      child: provider == null
          ? _initials()
          : Image(
              // Decoded at the drawn size, not at the size it was uploaded.
              image: ResizeImage.resizeIfNeeded(
                (size * MediaQuery.of(context).devicePixelRatio).round(),
                null,
                provider,
              ),
              width: size,
              height: size,
              fit: BoxFit.cover,
              // A picture that fails to load is the same case as none at all.
              errorBuilder: (_, __, ___) => _initials(),
              frameBuilder: (context, child, frame, wasSync) =>
                  wasSync || frame != null ? child : _initials(),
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
    return GestureDetector(
        onTap: onTap, behavior: HitTestBehavior.opaque, child: content);
  }

  Widget _initials() {
    final initial = initialOf(name);
    if (initial == null) {
      return Icon(Icons.person_outline,
          size: size * 0.5, color: AppColors.textDim);
    }
    // An Arabic initial is drawn by Cairo: the condensed display face has no
    // Arabic of its own, and its fallback drops the hamza off an أ at small
    // sizes. A Latin initial keeps the condensed face it was designed for.
    final arabic = RegExp(r'[\u0600-\u06FF]').hasMatch(initial);
    return Text(
      initial,
      style: AppTypography.title.copyWith(
        fontFamily: arabic ? 'Cairo' : null,
        fontSize: size * 0.38,
        color: Colors.white,
      ),
    );
  }
}
