import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

/// The filter pill: 36 tall, 18 radius, red when selected.
class AppChip extends StatelessWidget {
  const AppChip({
    super.key,
    required this.label,
    this.selected = false,
    this.onTap,
    this.accent = false,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;

  /// Red outline + red text, used by the muscle chips on the workout screen.
  final bool accent;

  @override
  Widget build(BuildContext context) {
    final Color background = selected ? AppColors.red : const Color(0xFF131313);
    final Color border = accent ? AppColors.red : AppColors.hairlineStrong;
    final Color text = accent ? AppColors.red : const Color(0xFFF2F2F2);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 36,
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 1),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: selected ? AppColors.red : border),
        ),
        child: Center(
          widthFactor: 1.0,
          heightFactor: 1.0,
          child: Text(
            label,
            style: AppTypography.label.copyWith(
              fontSize: 12,
              color: selected ? Colors.white : text,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}
