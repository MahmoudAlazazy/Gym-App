import 'package:flutter/material.dart';
import 'package:gym_app/core/ui/widgets/forward_arrow.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/week_days.dart';
import '../../../workouts/domain/repositories/session_repository.dart';
import '../../../workouts/presentation/widgets/exercise_title.dart';

/// The client's plan. Read-only: the coach set it. He can open a session and
/// log what he did, but he cannot change the plan itself.
class ClientPlanScreen extends StatelessWidget {
  const ClientPlanScreen({
    super.key,
    required this.sessions,
    this.coachName = 'Ahmed Khaled',
    this.onOpenSession,
  });

  final List<AssignedSession> sessions;
  final String coachName;
  final void Function(AssignedSession session)? onOpenSession;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => Navigator.of(context).maybePop(),
                    child: const Icon(Icons.arrow_back,
                        size: 22, color: Colors.white),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(AppLocalizations.of(context).yourPlanTitle,
                          style: AppTypography.screenTitle
                              .copyWith(fontSize: 26, height: 0.95)),
                      const SizedBox(height: 5),
                      Text(AppLocalizations.of(context).coachLine(coachName),
                          style: AppTypography.subtitle.copyWith(fontSize: 12)),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Expanded(
              child: sessions.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(28),
                        child: Text(
                          AppLocalizations.of(context).clientPlanEmpty,
                          textAlign: TextAlign.center,
                          style: AppTypography.subtitle
                              .copyWith(fontSize: 13, height: 1.5),
                        ),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      itemCount: sessions.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (context, i) => _card(context, sessions[i]),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _card(BuildContext context, AssignedSession s) {
    final done = s.status == 'done';
    final skipped = s.status == 'skipped';

    return GestureDetector(
      onTap: onOpenSession == null ? null : () => onOpenSession!(s),
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
              color: done ? const Color(0x332ECC71) : AppColors.hairline),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1C1C1C),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                      '${WeekDays.fullFor(AppLocalizations.of(context), s.scheduledFor)} '
                      '${s.scheduledFor.day} '
                      '${Formatters.monthName(s.scheduledFor, arabic: Localizations.localeOf(context).languageCode == 'ar')}',
                      style: AppTypography.label.copyWith(
                          fontSize: 11, color: AppColors.textSecondary)),
                ),
                const SizedBox(width: 8),
                Expanded(
                  // Never an ellipsis: a session's name wraps and the row grows.
                  child: ScriptText(s.title,
                      style: AppTypography.title
                          .copyWith(fontSize: 16, height: 1.2)),
                ),
                if (done)
                  const Icon(Icons.check_circle_rounded,
                      size: 20, color: AppColors.greenBright)
                else if (skipped)
                  const Icon(Icons.remove_circle_outline,
                      size: 20, color: AppColors.textDim)
                else
                  const DrillChevron(size: 20, color: AppColors.textDim),
              ],
            ),
            if (s.exercises.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                s.exercises
                        .map((e) => displayExerciseName(e.name))
                        .take(3)
                        .join(' · ') +
                    (s.exercises.length > 3
                        ? ' +${s.exercises.length - 3}'
                        : ''),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style:
                    AppTypography.subtitle.copyWith(fontSize: 12, height: 1.4),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
