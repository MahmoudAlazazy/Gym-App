import 'package:flutter/material.dart';

import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../domain/entities/week_plan.dart';

class PlanSessionCard extends StatelessWidget {
  const PlanSessionCard(this.title, this.meta,
      {super.key,
      required this.done,
      this.height = 73,
      this.session,
      this.onOpen});

  final String title;
  final String meta;
  final bool done;
  final double height;
  final PlanSession? session;

  /// Opens the session behind the card. Null leaves the card plain.
  final void Function(PlanSession)? onOpen;

  @override
  Widget build(BuildContext context) {
    final card = Container(
      height: height,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.hairline),
      ),
      child: Row(
        children: [
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ScriptText(title,
                  style: AppTypography.title
                      .copyWith(fontSize: 19, letterSpacing: -0.3)),
              const SizedBox(height: 3),
              ScriptText(meta,
                  style: AppTypography.subtitle.copyWith(fontSize: 13.5)),
            ],
          ),
          const Spacer(),
          if (done)
            const Icon(Icons.check_circle_rounded,
                size: 26, color: AppColors.greenBright)
          else
            Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.border, width: 1.5),
              ),
            ),
        ],
      ),
    );
    // A card with a session behind it opens that session; a row with no
    // assignment has nothing to open and stays a plain card.
    final id = session?.assignmentId;
    if (id == null || id.isEmpty || onOpen == null) return card;
    return GestureDetector(
      onTap: () => onOpen!(session!),
      behavior: HitTestBehavior.opaque,
      child: card,
    );
  }
}

class PlanGroupRow extends StatelessWidget {
  const PlanGroupRow(this.icon, this.title, this.meta,
      {super.key,
      required this.done,
      this.mine = false,
      this.day,
      this.onTap});

  final IconData icon;
  final String title;
  final String? meta;
  final bool done;
  final bool mine;
  final String? day;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: SizedBox(
        height: 56,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Icon(icon, size: 22, color: Colors.white),
              const SizedBox(width: 14),
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ScriptText(title,
                      style: AppTypography.title.copyWith(fontSize: 16)),
                  if (meta != null || day != null) ...[
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        if (day != null) ...[
                          Text(day!,
                              style: AppTypography.subtitle.copyWith(
                                  fontSize: 11.5, color: AppColors.textDim)),
                          if (meta != null) const SizedBox(width: 8),
                        ],
                        if (meta != null)
                          ScriptText(meta!,
                              style: AppTypography.subtitle
                                  .copyWith(fontSize: 12.5)),
                      ],
                    ),
                  ],
                ],
              ),
              const Spacer(),
              if (mine) ...[
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.red),
                  ),
                  child: Text(AppLocalizations.of(context).mineTag,
                      style: AppTypography.caption
                          .copyWith(fontSize: 10, color: AppColors.red)),
                ),
                const SizedBox(width: 10),
              ],
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.border, width: 1.5),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
