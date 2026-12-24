import 'package:flutter/material.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';
import '../../../../core/ui/muscle_names.dart';
import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../domain/entities/week_plan.dart';
import '../plan_session_text.dart';

/// The big card at the top of the plan: the session he walks into next.
///
/// It was two methods on the screen. The card is the way into that session, not
/// a picture of it: it opens the same page the row below opens, from the same
/// assignment.
class PlanNextCard extends StatelessWidget {
  const PlanNextCard({super.key, required this.session, this.onOpen});

  final PlanSession session;
  final void Function(PlanSession session)? onOpen;

  @override
  Widget build(BuildContext context) {
    final open =
        session.assignmentId == null ? null : () => onOpen?.call(session);
    return GestureDetector(
      onTap: open,
      behavior: HitTestBehavior.opaque,
      child: _NextCardBody(session: session),
    );
  }
}

class _NextCardBody extends StatelessWidget {
  const _NextCardBody({required this.session});

  final PlanSession session;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final arabic = Localizations.localeOf(context).languageCode == 'ar';
    final muscles = [
      for (final m in session.muscles) muscleName(m, arabic: arabic)
    ];
    return Container(
      // No fixed height: the muscles are one more line, and a card that clips
      // them is a card that hides what it was made to show.
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0x33E6171F)),
        gradient: const LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [Color(0xFF7A1216), Color(0xFF3A0C0E), AppColors.surfaceDeep],
          stops: [0, 0.55, 1],
        ),
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 10),
                ScriptText(sessionName(session, l),
                    style: AppTypography.title
                        .copyWith(fontSize: 20, letterSpacing: -0.3)),
                const SizedBox(height: 2),
                ScriptText(sessionSummary(session, l) ?? '',
                    style: AppTypography.subtitle.copyWith(
                        fontSize: 13, color: const Color(0xFFE8D6D6))),
                if (muscles.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  // The muscles, on their own line, wrapped: a session that works
                  // five of them says five of them.
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final muscle in muscles)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: const Color(0x26FFFFFF),
                            borderRadius: BorderRadius.circular(7),
                          ),
                          child: Text(muscle,
                              style: AppTypography.caption.copyWith(
                                  fontSize: 11,
                                  color: const Color(0xFFF3E4E4))),
                        ),
                    ],
                  ),
                ],
                const SizedBox(height: 14),
              ],
            ),
          ),
          Positioned(
            left: 14,
            top: -11,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              decoration: BoxDecoration(
                color: AppColors.red,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(AppLocalizations.of(context).nextUp,
                  style: AppTypography.label
                      .copyWith(fontSize: 11, fontWeight: FontWeight.w700)),
            ),
          ),
          // No tick here: this is the next session, and it is not done yet.
          // The tick belongs on the finished cards further down.
        ],
      ),
    );
  }
}
