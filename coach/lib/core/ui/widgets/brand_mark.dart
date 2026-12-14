import 'package:flutter/material.dart';

/// The launcher mark, clipped to the rounded frame it already draws.
///
/// The asset is a square PNG, so its corners are the icon's own black
/// background. On black that is invisible; over the gym photo it shows as a dark
/// square around the mark. The red frame in the art is a rounded rectangle whose
/// corner radius measures 0.205 of the edge on the 1024 px asset, so clipping at
/// that radius takes the corners off and leaves the frame itself alone.
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, required this.size});

  /// Edge length in logical pixels.
  final double size;

  static const double _frameCornerFraction = 0.205;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(size * _frameCornerFraction),
      child: Image.asset(
        'assets/branding/ic_launcher-1024.png',
        width: size,
        height: size,
        filterQuality: FilterQuality.medium,
      ),
    );
  }
}
