import 'package:flutter/material.dart';

import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/script_text.dart';

/// One of the numbers under a coach's name: an icon, the number, and a caption.
/// The value can be a widget when it needs its own styling.
class CoachStatTile extends StatelessWidget {
  const CoachStatTile({
    super.key,
    required this.icon,
    required this.value,
    this.caption,
  });

  final IconData icon;
  final Object value;
  final String? caption;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 81,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.hairline),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 21, color: Colors.white),
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 3),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: value is Widget
                  ? DefaultTextStyle.merge(
                      style: AppTypography.stat, child: value as Widget)
                  : Text('$value', style: AppTypography.stat),
            ),
          ),
          if (caption != null) ...[
            const SizedBox(height: 2),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: ScriptText(caption!,
                    style: AppTypography.subtitle.copyWith(fontSize: 11.5)),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
