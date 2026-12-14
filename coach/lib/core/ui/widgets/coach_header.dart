import 'package:flutter/material.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import 'demo_badge.dart';
import 'script_text.dart';
import 'user_avatar.dart';

/// The top of every tab: a small line, the screen's name in the display face,
/// and the coach's own face on the other side.
class CoachHeader extends StatelessWidget {
  const CoachHeader({
    super.key,
    required this.eyebrow,
    required this.title,
    this.avatarName,
    this.avatarUrl,
    this.demo = false,
    this.trailing,
  });

  final String eyebrow;
  final String title;
  final String? avatarName;
  final String? avatarUrl;
  final bool demo;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Flexible(
                    child: ScriptText(
                      eyebrow,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.caption.copyWith(
                        fontSize: 11,
                        letterSpacing: 1.4,
                        color: AppColors.textDim,
                      ),
                    ),
                  ),
                  if (demo) ...[
                    const SizedBox(width: 8),
                    DemoBadge(text: AppLocalizations.of(context).demoBadgeNote),
                  ],
                ],
              ),
              const SizedBox(height: 5),
              ScriptText(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.screenTitleFor(Directionality.of(context)).copyWith(
                      fontSize: 26,
                      height: 1.2,
                    ),
              ),
            ],
          ),
        ),
        if (trailing != null) trailing!,
        if (avatarName != null) UserAvatar(name: avatarName, photoUrl: avatarUrl, size: 44),
      ],
    );
  }
}
