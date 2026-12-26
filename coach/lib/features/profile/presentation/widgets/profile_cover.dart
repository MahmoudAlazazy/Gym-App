import 'package:flutter/material.dart';

import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../../../core/ui/widgets/user_avatar.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../../auth/domain/coach_profile.dart';

/// The coach's banner: his photo, his name, and the two numbers clients see.
class ProfileCover extends StatelessWidget {
  const ProfileCover({super.key, required this.profile});

  final CoachProfile? profile;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final name = profile?.displayName ?? '';
    return SizedBox(
      height: 208,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: Image.asset('assets/images/gym_bg.jpg', fit: BoxFit.cover),
          ),
          const Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0x99050505), Color(0xFF050505)],
                  stops: [0.1, 1],
                ),
              ),
            ),
          ),
          Positioned(
            left: 16,
            right: 16,
            bottom: 14,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                UserAvatar(name: name, photoUrl: profile?.avatarUrl, size: 64),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // The role chip and the demo badge share a narrow column;
                      // they scale down together instead of overflowing it.
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: AlignmentDirectional.centerStart,
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 2.5),
                              decoration: BoxDecoration(
                                color: AppColors.red,
                                borderRadius: BorderRadius.circular(7),
                              ),
                              child: ScriptText(l.coachRole,
                                  style: AppTypography.caption.copyWith(
                                      fontSize: 11,
                                      color: Colors.white,
                                      fontWeight: FontWeight.w700)),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 6),
                      ScriptText(name.isEmpty ? l.coachRole : name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.screenTitleFor(
                                  Directionality.of(context))
                              .copyWith(fontSize: 25)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            left: 16,
            right: 16,
            top: 14,
            // Two badges: the rating and the client count. Years of experience
            // is edited in the form below, so it is not repeated up here.
            child: Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                if (profile?.rating != null)
                  _badge('★ ${profile!.rating!.toStringAsFixed(1)}',
                      l.ratingLabel),
                if (profile?.clientsCount != null)
                  _badge('${profile!.clientsCount}', l.statClients),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _badge(String value, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xCC050505),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.hairlineStrong),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ScriptText(value,
              style: AppTypography.label.copyWith(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.gold)),
          const SizedBox(width: 5),
          ScriptText(label,
              style: AppTypography.caption.copyWith(fontSize: 9.5)),
        ],
      ),
    );
  }
}
