import 'package:flutter/material.dart';

import '../navigation/root_shell.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

/// The back control used by the inner screens.
///
/// It draws an arrow rather than a rotated bracket: Material's chevron icons
/// flip themselves with the text direction, which is how a row chevron ended up
/// pointing back into its own card on Arabic screens. The glyph is chosen here,
/// inside a fixed left-to-right context, so "back" always points the way the
/// screen reads.
class BackChevron extends StatelessWidget {
  const BackChevron({super.key, this.onTap, this.color = Colors.white});

  final VoidCallback? onTap;
  final Color color;

  @override
  Widget build(BuildContext context) {
    // Inside a root tab there is nothing to go back to: the tab is a sibling of
    // the others, not a pushed page, so the arrow would pop the whole shell.
    if (RootTabScope.of(context)) {
      return const SizedBox(width: 34, height: 34);
    }
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return GestureDetector(
      onTap: onTap ?? () => Navigator.of(context).maybePop(),
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: 34,
        height: 34,
        child: Center(
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: Icon(
              rtl ? Icons.arrow_forward_rounded : Icons.arrow_back_rounded,
              size: 21,
              color: color,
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
              Text(title, style: upright ? AppTypography.screenTitleUpright : AppTypography.screenTitle.copyWith(fontSize: 26)),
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
          const Expanded(child: Divider(color: AppColors.hairlineStrong, height: 1, thickness: 1)),
      ],
    );
  }
}
