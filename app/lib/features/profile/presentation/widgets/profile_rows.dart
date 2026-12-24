import 'package:flutter/material.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

import '../../../../core/constants/coach_defaults.dart';
import '../../../../core/ui/text_direction.dart';
import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/forward_arrow.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../../../core/ui/widgets/user_avatar.dart';

/// The rows the profile page is made of.
///
/// They were private methods on the screen. Same pixels: a titled card, a label
/// with its value, the coach row, and a row that opens another page.

/// A titled card: the small heading, then the rows inside one surface.
class ProfileSection extends StatelessWidget {
  const ProfileSection(this.heading, this.rows, {super.key});

  final String heading;
  final List<Widget> rows;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.only(start: 2),
          child: Text(heading,
              style: AppTypography.label.copyWith(
                  fontSize: 10.5,
                  letterSpacing: 1.2,
                  color: AppColors.textMuted)),
        ),
        const SizedBox(height: 8),
        Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.hairline),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(children: rows),
        ),
      ],
    );
  }
}

/// A label and its value. A value the profile does not have yet says so in
/// the muted colour instead of leaving a gap that reads as a bug.
class ProfileDetail extends StatelessWidget {
  const ProfileDetail(this.label, this.value, {super.key});

  final String label;
  final String? value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 13, 14, 13),
      child: Row(
        children: [
          Text(label,
              style: AppTypography.caption
                  .copyWith(fontSize: 12, color: AppColors.textDim)),
          const SizedBox(width: 14),
          // The value is pinned to the row's end edge by the layout, not by
          // the paragraph direction: a Latin value inside an Arabic row would
          // otherwise start from its own left and the two rows of a card would
          // not share an edge. The string still lays out in its own direction
          // inside that box, so a number and its currency stay LTR.
          Expanded(
            child: ScriptText(
              value ?? '—',
              textAlign: endAlignedText(context),
              maxLines: 2,
              style: AppTypography.label.copyWith(
                fontSize: 13,
                color: value == null ? AppColors.textMuted : Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Who trains him. A coach with no photo of his own shows the default artwork;
/// with no coach at all the row keeps the initial-only circle.
class ProfileCoachRow extends StatelessWidget {
  const ProfileCoachRow(this.t, this.coachName, {super.key});

  final AppLocalizations t;
  final String? coachName;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 11, 14, 11),
      child: Row(
        children: [
          UserAvatar(
            name: coachName,
            image: coachName == null ? null : CoachDefaults.defaultPhoto,
            size: 34,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: ScriptText(
              coachName ?? t.profileNoCoach,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.label.copyWith(
                fontSize: 13.5,
                color: coachName == null ? AppColors.textMuted : Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A row that opens another page, with the chevron that says so.
class ProfileLink extends StatelessWidget {
  const ProfileLink(this.label, this.icon, this.onTap, {super.key});

  final String label;
  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
        child: Row(
          children: [
            Icon(icon, size: 18, color: AppColors.textSecondary),
            const SizedBox(width: 12),
            Expanded(
                child: ScriptText(label,
                    style: AppTypography.label.copyWith(fontSize: 14))),
            const DrillChevron(size: 18, color: AppColors.textSecondary),
          ],
        ),
      ),
    );
  }
}
