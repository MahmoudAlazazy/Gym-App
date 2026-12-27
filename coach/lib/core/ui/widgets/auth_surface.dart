import 'dart:math' as math;

import 'package:flutter/material.dart';

/// The one place the auth screens' top and bottom insets are decided.
///
/// Every auth surface draws its own header and its own action at the bottom of
/// the frame, so both sit under the system's own furniture unless something
/// holds them clear of it: the clock and the icons at the top, the home
/// indicator at the bottom. This widget reads the view's own insets rather than
/// the paddings already consumed by anything above it, and it keeps a minimum
/// gap so a device that reports no inset still never draws a control flush
/// against the glass.
class AuthSafeArea extends StatelessWidget {
  const AuthSafeArea({super.key, required this.child});

  final Widget child;

  /// The smallest gap that still reads as clear of the system bars on a device
  /// that reports no inset at all.
  static const double _minTop = 20;
  static const double _minBottom = 12;

  @override
  Widget build(BuildContext context) {
    final view = MediaQuery.viewPaddingOf(context);
    return Padding(
      padding: EdgeInsets.only(
        top: math.max(view.top, _minTop),
        bottom: math.max(view.bottom, _minBottom),
      ),
      child: MediaQuery.removePadding(
        context: context,
        removeTop: true,
        removeBottom: true,
        child: child,
      ),
    );
  }
}
