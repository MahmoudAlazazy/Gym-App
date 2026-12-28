import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';
import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/load_states.dart';
import '../../../../core/ui/widgets/screen_header.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../../../core/utils/week_days.dart';
import '../../../../core/ui/navigation/app_routes.dart';
import '../../../../core/ui/widgets/pull_to_refresh.dart';
import '../../domain/entities/week_plan.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../plan_session_text.dart';
import '../week_plan_cubit.dart';
import '../widgets/plan_next_card.dart';
import '../widgets/plan_rows.dart';

/// Reference: "YOUR PLAN" - centred title with the coach under it, a week
/// strip with the selected day in red, then the week's sessions: the next one
/// highlighted, the finished ones ticked, the rest open.
///
/// Every session comes from [WeekPlan]. With no controller the screen runs on
/// [_demoWeek], which is the reference's own week.
class YourPlanScreen extends StatefulWidget {
  const YourPlanScreen(
      {super.key,
      this.controller,
      this.onOpenSession,
      this.onBuildOwn,
      this.onOpenPrograms,
      this.clock});

  /// Today, as the screen reads it. Null uses the device clock; a test passes a
  /// fixed day so the strip can be checked against a known date.
  final DateTime Function()? clock;

  final WeekPlanCubit? controller;

  /// Opens the session he tapped. Only rows that carry an assignment are
  /// tappable; a rest day or a label has nothing to open.
  final void Function(PlanSession session)? onOpenSession;

  /// The way into the builder, offered when the week is empty.
  final VoidCallback? onBuildOwn;

  /// The way to the ready-made programs, shown in the same place and under the
  /// same rule: only when the coach has not made a plan.
  final VoidCallback? onOpenPrograms;

  @override
  State<YourPlanScreen> createState() => _YourPlanScreenState();
}

/// The reference's week, used when there is no backend. It is the week of
/// Monday 16 November 2026, so the strip reads 16 to 22 with the same weekday
/// names the design shows.
WeekPlan _demoWeek(AppLocalizations l) => WeekPlan(
      weekIndex: 1,
      weeks: 4,
      coachName: 'Ahmed Khaled',
      programTitle: l.demoProgramTitle,
      sessions: [
        PlanSession(
          date: DateTime(2026, 12, 14),
          dayOfWeek: 1,
          title: l.demoPushDay,
          workoutId: 'demo-push',
          durationMinutes: 45,
          exerciseCount: 4,
        ),
        PlanSession(
          date: DateTime(2026, 12, 15),
          dayOfWeek: 2,
          title: l.demoPullDay,
          workoutId: 'demo-pull',
          durationMinutes: 45,
          exerciseCount: 5,
          done: true,
        ),
        PlanSession(
          date: DateTime(2026, 12, 16),
          dayOfWeek: 3,
          title: l.demoLegsDay,
          workoutId: 'demo-legs',
          durationMinutes: 50,
          exerciseCount: 5,
          done: true,
        ),
        PlanSession(
            date: DateTime(2026, 12, 17), dayOfWeek: 4, label: l.demoRestDay),
        PlanSession(
          date: DateTime(2026, 12, 18),
          dayOfWeek: 5,
          title: l.demoFullBody,
          workoutId: 'demo-full',
          durationMinutes: 40,
          exerciseCount: 4,
        ),
      ],
    );

class _YourPlanScreenState extends State<YourPlanScreen> {
  /// The day he tapped, as the strip's own index. Null means today, which is
  /// where the strip opens: a page that highlights Monday on a Wednesday is
  /// telling him the wrong day.
  final _day = ValueNotifier<int?>(null);

  /// Today, at midnight, from the screen's clock.
  DateTime get _today {
    final now = (widget.clock ?? DateTime.now)();
    return DateTime(now.year, now.month, now.day);
  }

  /// The strip's selected column: the day he tapped, else today's own column.
  /// Null when today is not in the week this page is showing, so no column is
  /// marked as today when today is not there.
  int? get _selectedIndex {
    final tapped = _day.value;
    if (tapped != null) return tapped;
    final today = _today;
    for (var i = 0; i < 7; i++) {
      if (_weekDates[i] == today) return i;
    }
    return null;
  }

  @override
  void dispose() {
    _day.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    final controller = widget.controller;
    if (controller != null && !controller.isDemo) {
      controller.load();
    }
  }

  WeekPlan? _statePlan;
  bool _busy = false;
  Object? _failure;

  WeekPlan get _view => _statePlan ?? _demoWeek(AppLocalizations.of(context));

  /// "45 دقيقة · 4 تمارين", built from what is known: a part with no data is
  /// left out rather than shown as a zero, and the words come from the language.
  /// The Sunday that starts the week the plan sits in.
  ///
  /// Sunday, not Monday, because the progress chart's axis starts on Sunday:
  /// the two are read one above the other, so they have to agree on which day
  /// is the first column.
  DateTime get _weekStart {
    final today = _today;
    final thisWeek = today.subtract(Duration(days: WeekDays.indexOf(today)));
    final sessions = _view.sessions;
    if (sessions.isEmpty) return thisWeek;
    // Today's week when the plan reaches into it; otherwise the week the plan
    // itself starts in, so a week of sessions is never left off the strip.
    final end = thisWeek.add(const Duration(days: 7));
    final reaches =
        sessions.any((s) => !s.date.isBefore(thisWeek) && s.date.isBefore(end));
    if (reaches) return thisWeek;
    final first = sessions.first.date;
    final day = DateTime(first.year, first.month, first.day);
    return day.subtract(Duration(days: WeekDays.indexOf(day)));
  }

  List<DateTime> get _weekDates => [
        for (var i = 0; i < 7; i++) _weekStart.add(Duration(days: i)),
      ];

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int?>(
      valueListenable: _day,
      builder: (context, _, __) => _plan(context),
    );
  }

  Widget _plan(BuildContext context) {
    final controller = widget.controller;
    if (controller == null) return _body(context);
    return BlocBuilder<WeekPlanCubit, WeekPlanState>(
      bloc: controller,
      builder: (context, state) {
        _statePlan = state.plan;
        _busy = state.busy;
        _failure = state.failure;
        return _body(context);
      },
    );
  }

  Widget _body(BuildContext context) {
    // A read that failed is not a demo week. Without this the screen falls back
    // to the sample sessions and shows them as his own plan, which is worse than
    // saying the app could not reach the server.
    final controller = widget.controller;
    if (controller != null && !controller.isDemo && _statePlan == null) {
      final failed = _failure != null;
      return Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: Center(
            child: failed
                ? Builder(builder: (context) {
                    final l = AppLocalizations.of(context);
                    final text = loadFailureText(l, _failure);
                    return LoadErrorState(
                      title: text.title,
                      message: text.message,
                      retryLabel: l.retry,
                      onRetry: _busy ? null : controller.load,
                    );
                  })
                : _busy
                    // A read that is still running is a spinner. A read that
                    // finished with nothing is not: it is a client whose coach
                    // has not sent a programme yet, and a spinner there spins
                    // for ever on a black page.
                    ? const SizedBox(
                        width: 26,
                        height: 26,
                        child: CircularProgressIndicator(
                            strokeWidth: 2.5, color: AppColors.red),
                      )
                    : EmptyState(
                        icon: Icons.event_note_outlined,
                        title: AppLocalizations.of(context).noProgramYet,
                        body: AppLocalizations.of(context).nothingScheduled,
                        // A client with no coach, or a coach who has not
                        // scheduled anything, builds his own plan: the builder
                        // has always existed and was reachable only from the
                        // screen index, so the empty week looked like a dead
                        // end and the only button on it retried the same read.
                        action: Wrap(
                          alignment: WrapAlignment.center,
                          spacing: 4,
                          children: [
                            TextButton(
                              onPressed: () {
                                // The screen's own way in when the route
                                // supplied one, and the builder's route when
                                // it did not: either way the empty week stops
                                // being a dead end.
                                final open = widget.onBuildOwn;
                                if (open != null) {
                                  open();
                                  return;
                                }
                                context
                                    .push(AppRoutes.ownPlanBuilder)
                                    .then((_) => controller.load());
                              },
                              child: Text(
                                  AppLocalizations.of(context).buildOwnPlan,
                                  style: AppTypography.label.copyWith(
                                      fontSize: 13, color: AppColors.red)),
                            ),
                            TextButton(
                              onPressed: controller.load,
                              child: Text(AppLocalizations.of(context).retry,
                                  style: AppTypography.label.copyWith(
                                      fontSize: 13,
                                      color: AppColors.textSecondary)),
                            ),
                          ],
                        ),
                      ),
          ),
        ),
      );
    }
    final dates = _weekDates;
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: PullToRefresh(
            onRefresh: widget.controller?.load,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(12, 34, 12, 84),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      BackChevron(
                          onTap: () => Navigator.of(context).maybePop()),
                      const SizedBox(width: 8),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(AppLocalizations.of(context).yourPlanTitle,
                              style: AppTypography.screenTitle
                                  .copyWith(fontSize: 28, height: 0.95)),
                          const SizedBox(height: 6),
                          Text(
                            // The line under the title follows the screen's own
                            // language, with no English left in it.
                            _view.coachName == null ||
                                    _view.coachName!.trim().isEmpty
                                ? AppLocalizations.of(context).homeNoCoachYet
                                : AppLocalizations.of(context)
                                    .planCoachLine(_view.coachName ?? ''),
                            style:
                                AppTypography.subtitle.copyWith(fontSize: 12.5),
                          ),
                        ],
                      ),
                      const Spacer(),
                      const Icon(Icons.calendar_month_outlined,
                          size: 22, color: Colors.white),
                    ],
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    height: 88,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        for (var i = 0; i < 7; i++)
                          Column(
                            children: [
                              ScriptText(
                                WeekDays.shortFor(AppLocalizations.of(context),
                                    _weekDates[i]),
                                style: AppTypography.subtitle.copyWith(
                                  fontSize: 12,
                                  color: i == _selectedIndex
                                      ? Colors.white
                                      : AppColors.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 7),
                              GestureDetector(
                                onTap: () => _day.value = i,
                                child: Container(
                                  width: 44,
                                  height: 44,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: i == _selectedIndex
                                        ? AppColors.red
                                        : AppColors.surface,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: i == _selectedIndex
                                          ? AppColors.red
                                          : AppColors.hairline,
                                    ),
                                  ),
                                  child: Text(
                                    '${dates[i].day}',
                                    style: AppTypography.title.copyWith(
                                      fontSize: 17,
                                      color: i == _selectedIndex
                                          ? Colors.white
                                          : AppColors.textSecondary,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  if (_view.isEmpty &&
                      widget.controller != null &&
                      !widget.controller!.isDemo) ...[
                    _buildOwnOffer(),
                    if (widget.onOpenPrograms != null) ...[
                      const SizedBox(height: 10),
                      _readyProgramsOffer(),
                    ],
                  ] else
                    ..._sessionList(),
                ],
              ),
            )),
      ),
    );
  }

  /// Nothing this week: no coach plan and nothing of his own, so the screen
  /// offers the builder instead of a blank page.
  Widget _buildOwnOffer() {
    final l = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 24, 8, 0),
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: AppColors.surface,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.hairline),
            ),
            child: const Icon(Icons.fitness_center_rounded,
                size: 28, color: AppColors.red),
          ),
          const SizedBox(height: 16),
          Text(l.noCoachPlanTitle,
              textAlign: TextAlign.center,
              style: AppTypography.title.copyWith(fontSize: 18)),
          const SizedBox(height: 8),
          Text(l.noCoachPlanBody,
              textAlign: TextAlign.center,
              style: AppTypography.subtitle.copyWith(
                  fontSize: 13, height: 1.6, color: AppColors.textSecondary)),
          const SizedBox(height: 20),
          SizedBox(
            height: 52,
            width: double.infinity,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.red,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
              ),
              onPressed: widget.onBuildOwn,
              icon:
                  const Icon(Icons.add_rounded, size: 20, color: Colors.white),
              label: Text(l.buildOwnPlan,
                  style: AppTypography.title
                      .copyWith(fontSize: 16, color: Colors.white)),
            ),
          ),
        ],
      ),
    );
  }

  /// The week as the design lays it out: the next session in its own card, the
  /// finished ones ticked, and everything else in one grouped panel. The second
  /// finished card is 65 high in the reference rather than 73, kept as drawn.
  /// One row, the same shape as the builder's offer under it, for the programs
  /// the club already made. It appears only when there is no coach plan.
  Widget _readyProgramsOffer() {
    final l = AppLocalizations.of(context);
    return GestureDetector(
      onTap: widget.onOpenPrograms,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 15),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.hairline),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.grid_view_rounded,
                size: 18, color: AppColors.textSecondary),
            const SizedBox(width: 8),
            Text(l.programsStart,
                style: AppTypography.label
                    .copyWith(fontSize: 13.5, color: AppColors.textPrimary)),
          ],
        ),
      ),
    );
  }

  List<Widget> _sessionList() {
    final l = AppLocalizations.of(context);
    // The big card is the coach's next session. His own always sit in the panel
    // below, where their tag and their tap are, done or not.
    // Today's own session, then the first one still ahead, and only then
    // whatever is left: the card is the next thing he trains, not the first row
    // of the list.
    final today = _today;
    final open = _view.sessions
        .where((s) => !s.done && s.workoutId != null && !s.mine)
        .toList(growable: false);
    final next = open.where((s) => s.date == today).firstOrNull ??
        open.where((s) => s.date.isAfter(today)).firstOrNull ??
        open.firstOrNull;
    final done = _view.sessions
        .where((s) => s.done && s.workoutId != null && !s.mine)
        .toList(growable: false);
    // Everything still open, in the week's own order, so a rest day sits where
    // it falls in the week rather than being pushed to the end.
    final grouped = _view.sessions
        .where((s) => s.mine || (!s.done && s != next))
        .toList(growable: false);

    return [
      if (next != null) ...[
        PlanNextCard(session: next, onOpen: widget.onOpenSession),
        const SizedBox(height: 8),
      ],
      for (var i = 0; i < done.length; i++) ...[
        PlanSessionCard(
          sessionName(done[i], l),
          sessionSummary(done[i], l) ?? '',
          done: true,
          height: i == 0 ? 73 : 65,
          session: done[i],
          onOpen: widget.onOpenSession,
        ),
        const SizedBox(height: 11),
      ],
      if (grouped.isNotEmpty)
        Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.hairline),
          ),
          child: Column(
            children: [
              for (var i = 0; i < grouped.length; i++) ...[
                if (i > 0) const Divider(color: AppColors.hairline, height: 1),
                PlanGroupRow(
                  grouped[i].isRestDay
                      ? Icons.local_cafe_rounded
                      : grouped[i].mine
                          ? Icons.person_rounded
                          : Icons.accessibility_new_rounded,
                  sessionName(grouped[i], l),
                  sessionSummary(grouped[i], l),
                  day: sessionDayLine(grouped[i].date, l),
                  done: false,
                  mine: grouped[i].mine,
                  onTap: grouped[i].assignmentId == null
                      ? null
                      : () => widget.onOpenSession?.call(grouped[i]),
                ),
              ],
            ],
          ),
        ),
      // The way in stays under the week, so he can build one even when the
      // coach already sent a plan.
      if (widget.onBuildOwn != null) ...[
        const SizedBox(height: 12),
        GestureDetector(
          onTap: widget.onBuildOwn,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 15),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.red, width: 1.3),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.add_rounded, size: 19, color: AppColors.red),
                const SizedBox(width: 8),
                Text(l.buildOwnPlan,
                    style: AppTypography.label
                        .copyWith(fontSize: 13.5, color: AppColors.red)),
              ],
            ),
          ),
        ),
      ],
    ];
  }

  /// The real day a row falls on, in the client's language: "الأربع 16".
}
