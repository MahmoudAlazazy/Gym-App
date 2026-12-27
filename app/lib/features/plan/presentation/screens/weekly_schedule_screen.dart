import 'package:flutter/material.dart';

import '../../../../core/ui/widgets/remote_photo.dart';

import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../domain/entities/week_plan.dart';
import '../../../../core/utils/week_days.dart';
import '../week_plan_cubit.dart';

/// The week as a strip of days over the selected day's sessions.
///
/// The day he picks is the day he reads: the strip carries the week, and the
/// cards under it are that day's sessions, each with the picture of the first
/// movement it opens with, taken from the catalogue.
class WeeklyScheduleScreen extends StatefulWidget {
  const WeeklyScheduleScreen({
    super.key,
    this.controller,
    this.onOpenSession,
    this.clock,
  });

  final WeekPlanCubit? controller;

  /// Opens the session he tapped. A rest day has nothing to open.
  final void Function(PlanSession session)? onOpenSession;

  /// Today, as the strip reads it. Null uses the device clock.
  final DateTime Function()? clock;

  @override
  State<WeeklyScheduleScreen> createState() => _WeeklyScheduleScreenState();
}

class _WeeklyScheduleScreenState extends State<WeeklyScheduleScreen> {
  /// The day he tapped, when he tapped one. A notifier rather than setState:
  /// the strip and the list under it are what a tap changes.
  final _day = ValueNotifier<DateTime?>(null);

  /// Counts finished reads, so the page redraws when the plan lands.
  final _loaded = ValueNotifier<int>(0);

  @override
  void dispose() {
    _day.dispose();
    _loaded.dispose();
    super.dispose();
  }

  DateTime get _today {
    final now = (widget.clock ?? DateTime.now)();
    return DateTime(now.year, now.month, now.day);
  }

  @override
  void initState() {
    super.initState();
    final controller = widget.controller;
    if (controller != null && !controller.isDemo) {
      controller.load().then((_) {
        if (mounted) _loaded.value = _loaded.value + 1;
      });
    }
  }

  WeekPlan? get _plan => widget.controller?.state.plan;

  /// The seven days of the week the plan covers, starting Monday, as the
  /// programme stores them.
  List<DateTime> get _week {
    final today = _today;
    final monday = today.subtract(Duration(days: today.weekday - 1));
    return [
      for (var i = 0; i < 7; i++)
        DateTime(monday.year, monday.month, monday.day + i)
    ];
  }

  DateTime get _selected => _day.value ?? _today;

  List<PlanSession> get _sessions {
    final plan = _plan;
    if (plan == null) return const [];
    final day = _selected;
    return plan.sessions
        .where((s) =>
            s.date.year == day.year &&
            s.date.month == day.month &&
            s.date.day == day.day)
        .toList(growable: false);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([_day, _loaded]),
      builder: (context, _) => _page(context),
    );
  }

  Widget _page(BuildContext context) {
    final l = AppLocalizations.of(context);
    final sessions = _sessions;
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
              child: Row(
                children: [
                  Expanded(
                    child: ScriptText(l.weeklyScheduleTitle,
                        style: AppTypography.title
                            .copyWith(fontSize: 24, letterSpacing: -0.5)),
                  ),
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: const Color(0x29FF3B3B),
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: const Icon(Icons.calendar_month_rounded,
                        size: 19, color: AppColors.red),
                  ),
                ],
              ),
            ),
            SizedBox(height: 76, child: _strip(l)),
            const SizedBox(height: 14),
            Expanded(
              child: sessions.isEmpty
                  ? _empty(l)
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                      itemCount: sessions.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 12),
                      itemBuilder: (context, i) => _card(sessions[i], l),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _strip(AppLocalizations l) {
    final days = _week;
    final selected = _selected;
    return ListView.separated(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      itemCount: days.length,
      separatorBuilder: (_, __) => const SizedBox(width: 8),
      itemBuilder: (context, i) {
        final day = days[i];
        final on = day == selected;
        final has = (_plan?.sessions ?? const <PlanSession>[])
            .any((s) => s.date == day && s.workoutId != null);
        return GestureDetector(
          onTap: () => _day.value = day,
          child: Container(
            width: 58,
            decoration: BoxDecoration(
              color: on ? AppColors.red : AppColors.surface,
              borderRadius: BorderRadius.circular(14),
              border:
                  Border.all(color: on ? AppColors.red : AppColors.hairline),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ScriptText(WeekDays.shortFor(l, day),
                    style: AppTypography.caption.copyWith(
                        fontSize: 9.5,
                        color: on ? Colors.white : AppColors.textMuted)),
                const SizedBox(height: 4),
                ScriptText('${day.day}',
                    style: AppTypography.label.copyWith(
                        fontSize: 15,
                        color: on ? Colors.white : AppColors.textPrimary)),
                const SizedBox(height: 5),
                Container(
                  width: 5,
                  height: 5,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: has
                        ? (on ? Colors.white : AppColors.red)
                        : Colors.transparent,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _empty(AppLocalizations l) => Center(
        child: ScriptText(l.restDayBody,
            style: AppTypography.subtitle
                .copyWith(fontSize: 13.5, color: AppColors.textMuted)),
      );

  /// One session: its first movement's still, the hour, the name and what it
  /// asks of him.
  Widget _card(PlanSession session, AppLocalizations l) {
    final arabic = Localizations.localeOf(context).languageCode == 'ar';
    final title = (arabic ? session.titleAr : session.title) ??
        session.label ??
        l.sessionWord;
    final still = session.firstStillUrl;
    final card = Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.hairline),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Container(
              width: 62,
              height: 62,
              color: AppColors.surfaceAlt,
              child: still == null
                  ? const Icon(Icons.fitness_center_rounded,
                      size: 22, color: AppColors.textDim)
                  : RemotePhoto(still,
                      fit: BoxFit.contain,
                      filterQuality: FilterQuality.medium,
                      errorWidget: const Icon(Icons.fitness_center_rounded,
                          size: 22, color: AppColors.textDim)),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ScriptText(title,
                    maxLines: 2,
                    style: AppTypography.label.copyWith(fontSize: 14)),
                const SizedBox(height: 4),
                ScriptText(_meta(session, l),
                    style: AppTypography.caption
                        .copyWith(fontSize: 10.5, color: AppColors.textMuted)),
              ],
            ),
          ),
          if (session.done)
            const Icon(Icons.check_circle_rounded,
                size: 22, color: AppColors.greenBright)
          else
            const Icon(Icons.chevron_left_rounded,
                size: 20, color: AppColors.textDim),
        ],
      ),
    );
    final open = widget.onOpenSession;
    if (open == null || session.assignmentId == null) return card;
    return GestureDetector(
      onTap: () => open(session),
      behavior: HitTestBehavior.opaque,
      child: card,
    );
  }

  String _meta(PlanSession session, AppLocalizations l) {
    final parts = <String>[
      if (session.exerciseCount > 0) l.homeExercisesOnly(session.exerciseCount),
      if (session.durationMinutes != null)
        l.homeMinutesOnly(session.durationMinutes!),
    ];
    return parts.isEmpty
        ? WeekDays.shortFor(l, session.date)
        : parts.join(' · ');
  }
}
