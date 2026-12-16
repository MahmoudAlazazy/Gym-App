import 'dart:ui';

import 'package:flutter/material.dart';

/// One of the owner's artworks, filling the screen on any device.
///
/// Two modes, because a single fixed frame cannot cover every ratio without
/// cutting the subject out of it:
///
///  * when the screen's aspect ratio is within [tolerance] of the artwork's own,
///    the artwork is drawn with [BoxFit.cover] and crops a few percent at most;
///  * outside that band the artwork is drawn whole with [BoxFit.contain] and the
///    leftover space is the same artwork, blurred and dimmed, so there is never a
///    letterbox bar and never a stretched pixel.
///
/// It is the same widget for the splash and for the coach success screen, so the
/// two behave identically on a tall phone, a 16:9 screen and a tablet.
class ArtworkBackdrop extends StatelessWidget {
  const ArtworkBackdrop({
    super.key,
    required this.image,
    required this.frameAspect,
    this.tolerance = 0.12,
    this.fillBlur = 18,
    this.fillDim = const Color(0x66050505),
  });

  final ImageProvider image;

  /// The artwork's own width / height.
  final double frameAspect;

  /// How far the screen may drift from [frameAspect] before cover starts eating
  /// the subject.
  final double tolerance;

  final double fillBlur;
  final Color fillDim;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final screenAspect = constraints.maxWidth / constraints.maxHeight;
        final drift = (screenAspect / frameAspect - 1).abs();
        if (drift <= tolerance) {
          return SizedBox.expand(
            child: Image(
                image: image, fit: BoxFit.cover, alignment: Alignment.center),
          );
        }
        return Stack(
          fit: StackFit.expand,
          children: [
            ImageFiltered(
              imageFilter: ImageFilter.blur(
                  sigmaX: fillBlur, sigmaY: fillBlur, tileMode: TileMode.clamp),
              child: Image(
                  image: image, fit: BoxFit.cover, alignment: Alignment.center),
            ),
            ColoredBox(color: fillDim),
            Image(
                image: image, fit: BoxFit.contain, alignment: Alignment.center),
          ],
        );
      },
    );
  }
}
