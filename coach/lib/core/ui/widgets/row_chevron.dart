import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// The chevron on a tappable row.
///
/// Its job is to say "this opens something", so it has to point the way the
/// screen reads: to the left on an Arabic screen, where the row's edge is on the
/// left, and to the right in English. Material's chevron icons flip themselves
/// with the text direction, which is how this one ended up pointing back into
/// the card; drawing it in a fixed left-to-right context and choosing the glyph
/// here keeps it honest in both languages.
class RowChevron extends StatelessWidget {
  const RowChevron({super.key, this.size = 20, this.color = AppColors.textDim});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Icon(rtl ? Icons.chevron_left : Icons.chevron_right, size: size, color: color),
    );
  }
}
