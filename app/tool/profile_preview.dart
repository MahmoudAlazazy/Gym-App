// A preview of the profile as designed: grouped sections in the reference's
// shape, filled only with screens the app really ships. It is not the shipped
// screen and changes nothing in it; it exists so the design can be looked at
// before any of it is built.
import 'package:flutter/material.dart';
import 'package:gym_app/core/ui/theme/app_colors.dart';
import 'package:gym_app/core/ui/theme/app_typography.dart';
import 'package:gym_app/core/ui/widgets/forward_arrow.dart';
import 'package:gym_app/core/ui/widgets/script_text.dart';
import 'package:gym_app/core/ui/widgets/user_avatar.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

class ProfilePreview extends StatelessWidget {
  const ProfilePreview({
    super.key,
    required this.name,
    this.account,
    this.coachName,
  });

  final String name;
  final String? account;
  final String? coachName;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 24, 16, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(t.profileTitle,
                  style:
                      AppTypography.screenTitleFor(Directionality.of(context))
                          .copyWith(fontSize: 24)),
              const SizedBox(height: 18),
              _header(context, t),
              const SizedBox(height: 22),
              _section(t.profileMyInfo, [
                _row(t.profileMyInfoRow, Icons.badge_outlined),
              ]),
              const SizedBox(height: 18),
              _section(t.profileTraining, [
                _row(t.profileTargets, Icons.flag_outlined),
                _row(t.profilePushDay, Icons.fitness_center_rounded),
                _row(t.profileWorkoutPlan, Icons.event_note_outlined),
                _row(t.profileMeals, Icons.restaurant_outlined),
                _row(t.profileExerciseBrowse, Icons.grid_view_rounded),
              ]),
              const SizedBox(height: 18),
              _section(t.profileAccount, [
                _row(t.profileFormCheck, Icons.videocam_outlined),
                _row(t.profileCredits, Icons.photo_library_outlined),
                _row(t.profileMessageCoach, Icons.chat_bubble_outline_rounded),
                _row(t.profileMembership, Icons.card_membership_outlined),
                _row(t.profileNotifications, Icons.notifications_none_rounded),
              ]),
              const SizedBox(height: 24),
              Text(t.profileDanger,
                  style: AppTypography.label.copyWith(
                      fontSize: 10.5,
                      letterSpacing: 1.2,
                      color: AppColors.red)),
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: const Color(0x14E6171F),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0x55E6171F)),
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                  child: Row(
                    children: [
                      const Icon(Icons.logout_rounded,
                          size: 20, color: AppColors.red),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            ScriptText(t.signOut,
                                style: AppTypography.label.copyWith(
                                    fontSize: 14, color: AppColors.red)),
                            const SizedBox(height: 3),
                            Text(t.profileSignOutBody,
                                style: AppTypography.caption
                                    .copyWith(fontSize: 11)),
                          ],
                        ),
                      ),
                      const ForwardArrow(size: 18, color: AppColors.red),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// The person, his account and who trains him: one block, no card.
  Widget _header(BuildContext context, AppLocalizations t) => Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          UserAvatar(
              name: name, photoUrl: null, size: 76, showChangeBadge: false),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ScriptText(name,
                    style:
                        AppTypography.screenTitleFor(Directionality.of(context))
                            .copyWith(fontSize: 22)),
                if (account != null) ...[
                  const SizedBox(height: 4),
                  Text(account!,
                      style: AppTypography.subtitle.copyWith(fontSize: 12.5)),
                ],
                if (coachName != null) ...[
                  const SizedBox(height: 4),
                  Text(t.coachLine(coachName!),
                      style: AppTypography.caption.copyWith(fontSize: 12)),
                ],
              ],
            ),
          ),
        ],
      );

  Widget _section(String title, List<Widget> rows) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 4, bottom: 8),
            child: Text(title,
                style: AppTypography.label.copyWith(
                    fontSize: 10.5,
                    letterSpacing: 1.2,
                    color: AppColors.textDim)),
          ),
          Container(
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.hairline),
            ),
            child: Column(
              children: [
                for (var i = 0; i < rows.length; i++) ...[
                  if (i > 0)
                    const Divider(
                        height: 1, thickness: 1, color: AppColors.hairline),
                  rows[i],
                ],
              ],
            ),
          ),
        ],
      );

  Widget _row(String label, IconData icon) => Padding(
        padding: const EdgeInsets.fromLTRB(14, 13, 14, 13),
        child: Row(
          children: [
            Icon(icon, size: 20, color: AppColors.textSecondary),
            const SizedBox(width: 12),
            Expanded(
              child: ScriptText(label,
                  style: AppTypography.label.copyWith(fontSize: 14)),
            ),
            const ForwardArrow(size: 18, color: AppColors.textDim),
          ],
        ),
      );
}
