import 'package:flutter/material.dart';

/// An arrow that points the way the language reads.
///
/// Material's `arrow_forward` and `chevron_right` do not mirror on their own,
/// so in Arabic "next" and "open" pointed back the way the reader came from.
/// These two widgets pick the glyph from the ambient direction, which keeps
/// every forward cue in the app pointing forward.
class ForwardArrow extends StatelessWidget {
  const ForwardArrow({super.key, this.size = 18, this.color = Colors.white});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return Icon(rtl ? Icons.arrow_back : Icons.arrow_forward,
        size: size, color: color);
  }
}

/// A "this opens something" chevron, pointing the way the language reads.
class DrillChevron extends StatelessWidget {
  const DrillChevron({super.key, this.size = 18, this.color = Colors.white});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return Icon(rtl ? Icons.chevron_left : Icons.chevron_right,
        size: size, color: color);
  }
}
