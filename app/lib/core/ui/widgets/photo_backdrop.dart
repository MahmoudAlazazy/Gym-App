import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Full-bleed photo behind a screen, cropped 1:1 from the client's own
/// reference, faded to black so text stays readable. Never stock imagery.
class PhotoBackdrop extends StatelessWidget {
  const PhotoBackdrop({
    super.key,
    required this.asset,
    this.darken = 0.25,
    this.fadeFrom = 0.42,
  });

  final String asset;
  final double darken;
  final double fadeFrom;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(asset, fit: BoxFit.cover, alignment: Alignment.topCenter),
        ColoredBox(color: Colors.black.withOpacity(darken)),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                AppColors.background.withOpacity(0.15),
                AppColors.background.withOpacity(0.35),
                AppColors.background.withOpacity(0.92),
                AppColors.background,
              ],
              stops: [0, fadeFrom * 0.75, fadeFrom, 0.92],
            ),
          ),
        ),
      ],
    );
  }
}
