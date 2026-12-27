import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// His gym photograph behind a whole screen, full bleed, with a scrim heavy
/// enough that a field, a label and a button all stay readable over it.
///
/// The composition puts the rack and the red light on the right of the frame, so
/// the crop is anchored right: a tall phone loses empty floor on the left rather
/// than the rack. Never stock imagery; this is his own artwork.
class AuthBackdrop extends StatelessWidget {
  const AuthBackdrop({super.key, required this.asset, this.darken = 0.58});

  final String asset;

  /// How much black sits over the photograph before the gradient does its part.
  final double darken;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(asset, fit: BoxFit.cover, alignment: Alignment.centerRight),
        ColoredBox(color: Colors.black.withOpacity(darken)),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                AppColors.background.withOpacity(0.55),
                AppColors.background.withOpacity(0.30),
                AppColors.background.withOpacity(0.72),
                AppColors.background.withOpacity(0.90),
              ],
              stops: const [0, 0.34, 0.72, 1],
            ),
          ),
        ),
      ],
    );
  }
}
