import 'package:flutter/material.dart';

import '../navigation/root_shell.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

/// Back chevron used by the inner screens.
class BackChevron extends StatelessWidget {
  const BackChevron({super.key, this.onTap, this.color = Colors.white});

  final VoidCallback? onTap;
  final Color color;

  @override
  Widget build(BuildContext context) {
    // Inside a root tab there is nothing to go back to: the tab is a sibling of
    // the others, not a pushed page, so the arrow would pop the whole shell.
    // Inside a root tab there is nothing behind it to go back to, whatever
    // onTap the screen passed: the tab is a sibling of the others, and an arrow
    // there would pop the whole shell.
    if (RootTabScope.of(context)) {
      return const SizedBox(width: 34, height: 34);
    }
    return GestureDetector(
      onTap: onTap ?? () => Navigator.of(context).maybePop(),
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: 34,
        height: 34,
        child: Center(
          // The chevron points at the edge the back control lives on: right in
          // Arabic, left in English. One widget, both directions.
          child: Transform.rotate(
            // The corner points at the back edge: left in English, right in
            // Arabic. A quarter turn the other way is what mirrors it; half a
            // turn less than that leaves it pointing at the floor.
            angle: Directionality.of(context) == TextDirection.rtl
                ? -2.356194
                : 0.785398,
            child: Container(
              width: 11,
              height: 11,
              decoration: BoxDecoration(
                border: Border(
                  left: BorderSide(color: color, width: 2),
                  bottom: BorderSide(color: color, width: 2),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Centred italic title with an optional subtitle and a right side action.
class ScreenTitleBar extends StatelessWidget {
  const ScreenTitleBar({
    super.key,
    required this.title,
    this.subtitle,
    this.upright = false,
    this.leading,
    this.trailing,
  });

  final String title;
  final String? subtitle;
  final bool upright;
  final Widget? leading;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 58,
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (leading != null) Positioned(left: 6, child: leading!),
          if (trailing != null) Positioned(right: 6, child: trailing!),
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(title,
                  style: upright
                      ? AppTypography.screenTitleUpright
                      : AppTypography.screenTitle.copyWith(fontSize: 26)),
              if (subtitle != null) ...[
                const SizedBox(height: 5),
                Text(subtitle!, style: AppTypography.subtitle),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

/// The thin rule used next to a section title ("Today's workout ────").
class SectionTitle extends StatelessWidget {
  const SectionTitle({super.key, required this.text, this.trailing});

  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(text, style: AppTypography.sectionTitle),
        const SizedBox(width: 12),
        if (trailing != null)
          trailing!
        else
          const Expanded(
              child: Divider(
                  color: AppColors.hairlineStrong, height: 1, thickness: 1)),
      ],
    );
  }
}
