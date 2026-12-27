import 'package:flutter/material.dart';

import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../../../core/utils/date_labels.dart';
import '../../../../l10n/generated/app_localizations.dart';

/// The line between two days in a thread.
Widget chatDayDivider(AppLocalizations l, String day, DateTime at, {required bool first}) {
  return Padding(
    padding: EdgeInsets.only(top: first ? 2 : 14, bottom: 10),
    child: Row(
      children: [
        const Expanded(child: Divider(height: 1, thickness: 1, color: AppColors.hairline)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: ScriptText(
            '${day.toUpperCase()} · ${DateLabels.time(at)}',
            style: AppTypography.caption.copyWith(fontSize: 9, color: AppColors.textDim, letterSpacing: .4),
          ),
        ),
        const Expanded(child: Divider(height: 1, thickness: 1, color: AppColors.hairline)),
      ],
    ),
  );
}
