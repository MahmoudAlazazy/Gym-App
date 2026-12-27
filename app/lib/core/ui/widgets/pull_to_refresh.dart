import 'package:flutter/material.dart';

/// A pull on a screen reads its data again.
///
/// The callback is the screen's own read, the one it opens with, so the gesture
/// shows what the server holds now rather than a copy of what is already drawn.
/// The spinner stays until that read finishes, and the screen keeps its rows
/// while it runs: nothing is rebuilt from the start.
///
/// With no callback - a build with no backend, a golden, a page with nothing to
/// read - this is the scrollable itself, unchanged.
class PullToRefresh extends StatelessWidget {
  const PullToRefresh({
    super.key,
    required this.onRefresh,
    required this.child,
  });

  final Future<void> Function()? onRefresh;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final refresh = onRefresh;
    if (refresh == null) return child;
    return RefreshIndicator(onRefresh: refresh, child: child);
  }
}
