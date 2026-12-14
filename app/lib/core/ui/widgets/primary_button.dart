import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

/// The red pill from every reference screen.
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    this.onPressed,
    this.height = 50,
    this.radius = 14,
    this.icon,
    this.expanded = true,
    this.background = AppColors.red,
  });

  final String label;
  final VoidCallback? onPressed;
  final double height;
  final double radius;
  final Widget? icon;
  final bool expanded;
  final Color background;

  @override
  Widget build(BuildContext context) {
    final child = Row(
      mainAxisSize: expanded ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(label, style: AppTypography.button),
        if (icon != null) ...[const SizedBox(width: 14), icon!],
      ],
    );

    return SizedBox(
      height: height,
      width: expanded ? double.infinity : null,
      child: Material(
        color: onPressed == null ? background.withOpacity(0.5) : background,
        borderRadius: BorderRadius.circular(radius),
        child: InkWell(
          borderRadius: BorderRadius.circular(radius),
          onTap: onPressed,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: expanded ? 0 : 26),
            child: Center(child: child),
          ),
        ),
      ),
    );
  }
}
