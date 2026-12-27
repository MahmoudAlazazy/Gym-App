import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import 'script_text.dart';

/// One number with its name under it. The number is the thing he reads first,
/// so it is the display face and the label is small and quiet.
class StatTile extends StatelessWidget {
  const StatTile({
    super.key,
    required this.value,
    required this.label,
    this.icon,
    this.accent = false,
    this.onTap,
  });

  final String value;
  final String label;
  final IconData? icon;
  final bool accent;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.fromLTRB(13, 12, 13, 12),
        decoration: BoxDecoration(
          color: accent ? const Color(0xFF170A0B) : AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: accent ? const Color(0x55E6171F) : AppColors.hairline,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                ScriptText(
                  value,
                  style: AppTypography.screenTitle.copyWith(
                    fontSize: 30,
                    height: 1,
                    fontStyle: FontStyle.normal,
                    color: accent ? AppColors.red : AppColors.textPrimary,
                  ),
                ),
                const Spacer(),
                if (icon != null)
                  Icon(icon, size: 17, color: AppColors.textDim),
              ],
            ),
            const SizedBox(height: 7),
            ScriptText(
              label,
              maxLines: 2,
              style: AppTypography.caption.copyWith(fontSize: 11, color: AppColors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}
