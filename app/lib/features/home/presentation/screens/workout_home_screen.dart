import 'package:flutter/material.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';
import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../../../core/utils/formatters.dart';
import '../../domain/entities/home_overview.dart';
import '../home_controller.dart';

/// Reference: the workout home - a photo hero with the app mark and a menu
/// button over it, "WORKOUT PLAN" over a big session title, the muscles the
/// session trains, the accent button, the week's dots, and today's exercises in
/// one card.
///
/// Everything on it is the client's own: the session and its exercises are the
/// ones his coach assigned, the muscles are the ones those exercises name, and
/// the dots are the assignments of this week. There is no energy card because
/// the app records no burned calories; a card with a number nobody logged is the
/// one thing this screen will not do.
class WorkoutHomeScreen extends StatefulWidget {
  const WorkoutHomeScreen({
    super.key,
    this.controller,
    this.onViewPlan,
    this.onOpenWorkout,
    this.onMenu,
  });

  final HomeController? controller;

  /// Opens the week plan. Null in a golden, where nothing is tapped.
  final VoidCallback? onViewPlan;

  /// Opens today's session itself. Null in a golden.
  final VoidCallback? onOpenWorkout;

  /// The menu button over the photo. Null in a golden.
  final VoidCallback? onMenu;

  @override
  State<WorkoutHomeScreen> createState() => _WorkoutHomeScreenState();
}

class _WorkoutHomeScreenState extends State<WorkoutHomeScreen> {
  @override
  void initState() {
    super.initState();
    final controller = widget.controller;
    if (controller != null && !controller.isDemo) controller.load();
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    if (controller == null) return _body();
    return AnimatedBuilder(animation: controller, builder: (context, _) => _body());
  }

  HomeOverview? get _overview => widget.controller?.overview;

  Widget _body() {
    final l = AppLocalizations.of(context);
    final controller = widget.controller;
    if (controller != null && controller.overview == null) {
      if (controller.failure != null) {
        return Scaffold(
          backgroundColor: AppColors.background,
          body: SafeArea(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.cloud_off_rounded, size: 34, color: AppColors.red),
                    const SizedBox(height: 12),
                    Text(l.homeFailed, textAlign: TextAlign.center),
                    const SizedBox(height: 14),
                    TextButton(onPressed: controller.load, child: Text(l.retry)),
                  ],
                ),
              ),
            ),
          ),
        );
      }
      return const Scaffold(
        backgroundColor: AppColors.background,
        body: Center(child: CircularProgressIndicator(color: AppColors.red)),
      );
    }
    final today = _overview?.today;
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _hero(today),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 18, 16, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _todayCard(today),
                    const SizedBox(height: 14),
                    _weekCard(),
                    if ((_overview?.upcomingSessions ?? const []).isNotEmpty) ...[
                      const SizedBox(height: 14),
                      _sessionsCard(_overview!.upcomingSessions),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _hero(TodayWorkout? today) {
    final l = AppLocalizations.of(context);
    final week = _overview?.weekWorkouts ?? const <WeekWorkout>[];
    return SizedBox(
      height: 336,
      width: double.infinity,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Positioned.fill, so the photo covers the full width at any aspect
          // ratio instead of sitting inset in the middle of the band.
          Positioned.fill(
            // Scaled a little past the frame and clipped: the photo's own right
            // edge is a bright wall that reads as a seam against the page, and
            // the extra 16% pushes it outside the frame instead of showing it.
            child: ClipRect(
              child: Transform.scale(
                scale: 1.16,
                child: Image.asset('assets/images/hero_workout_plan.jpg',
                    fit: BoxFit.cover, alignment: Alignment.topCenter),
              ),
            ),
          ),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xB3050505), Color(0x66050505), Color(0xF2050505)],
                stops: [0, 0.45, 1],
              ),
            ),
          ),
          // The mark on one side and the menu on the other, placed rather than
          // laid out in a Row: a Row reverses with the text direction and puts
          // the mark where the reference has the menu.
          Positioned(
            top: 12,
            left: 16,
            child: Text('FIT CLUB',
                style: AppTypography.label.copyWith(
                    fontSize: 13,
                    letterSpacing: 3,
                    fontWeight: FontWeight.w800,
                    color: Colors.white)),
          ),
          Positioned(
            top: 8,
            right: 12,
            child: GestureDetector(
              onTap: widget.onMenu,
              child: const Padding(
                padding: EdgeInsets.all(4),
                child: Icon(Icons.menu_rounded, size: 24, color: Colors.white),
              ),
            ),
          ),
          Positioned(
            left: 16,
            right: 16,
            bottom: 20,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l.workoutPlanLabel,
                    style: AppTypography.label.copyWith(
                        fontSize: 10.5,
                        // Letter spacing pulls Arabic letters apart and breaks
                        // their joining, so it is for the Latin label only.
                        letterSpacing: _tracking(context, 2.4),
                        color: AppColors.textSecondary)),
                const SizedBox(height: 8),
                ScriptText(today?.title ?? l.restDay,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.heroTitle.copyWith(fontSize: 34, height: 1.05)),
                if ((today?.focus.isNotEmpty ?? false)) ...[
                  const SizedBox(height: 8),
                  ScriptText(today!.focus.join(' · '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.subtitle.copyWith(fontSize: 12.5)),
                ],
                const SizedBox(height: 14),
                Row(
                  children: [
                    _accentButton(l.viewPlan, widget.onViewPlan),
                    const Spacer(),
                    if (week.isNotEmpty) _dots(week),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _accentButton(String label, VoidCallback? onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
        decoration: BoxDecoration(
          color: AppColors.red,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(label,
                style: AppTypography.button.copyWith(fontSize: 12.5, letterSpacing: 0.4)),
            const SizedBox(width: 8),
            const Icon(Icons.arrow_forward_rounded, size: 16, color: Colors.white),
          ],
        ),
      ),
    );
  }

  /// One dot per session this week, the one for today filled. It is the week the
  /// coach actually scheduled, not a fixed count of five.
  Widget _dots(List<WeekWorkout> week) {
    final now = DateTime.now();
    var current = -1;
    for (var i = 0; i < week.length; i++) {
      final date = week[i].date;
      if (date.year == now.year && date.month == now.month && date.day == now.day) {
        current = i;
        break;
      }
    }
    // On a rest day the dot belongs to the next session the coach scheduled,
    // which is the next thing this screen is about.
    if (current < 0) {
      for (var i = 0; i < week.length; i++) {
        final d = week[i].date;
        if (!d.isBefore(DateTime(now.year, now.month, now.day))) {
          current = i;
          break;
        }
      }
    }
    if (current < 0 && week.isNotEmpty) current = week.length - 1;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < week.length; i++)
          Container(
            width: i == current ? 18 : 6,
            height: 6,
            margin: const EdgeInsets.only(left: 4),
            decoration: BoxDecoration(
              color: i == current ? AppColors.red : const Color(0x66FFFFFF),
              borderRadius: BorderRadius.circular(3),
            ),
          ),
      ],
    );
  }

  Widget _todayCard(TodayWorkout? today) {
    final l = AppLocalizations.of(context);
    final exercises = today?.exercises ?? const <WorkoutExercise>[];
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 6),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(l.todaysWorkout,
                  style: AppTypography.sectionTitle.copyWith(fontSize: 14, letterSpacing: 0.2)),
              const Spacer(),
              if (exercises.isNotEmpty)
                Text('${exercises.length}',
                    style: AppTypography.label
                        .copyWith(fontSize: 12.5, color: AppColors.textSecondary)),
            ],
          ),
          const SizedBox(height: 6),
          if (today == null)
            Padding(
              padding: const EdgeInsets.only(bottom: 10, top: 2),
              child: Text(l.restDayBody,
                  style: AppTypography.subtitle.copyWith(fontSize: 12.5, height: 1.4)),
            )
          else if (exercises.isEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 10, top: 2),
              child: Text(l.sessionEmptyBody,
                  style: AppTypography.subtitle.copyWith(fontSize: 12.5, height: 1.4)),
            )
          else
            for (var i = 0; i < exercises.length; i++)
              GestureDetector(
                onTap: widget.onOpenWorkout,
                behavior: HitTestBehavior.opaque,
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(
                    border: i == 0
                        ? null
                        : const Border(top: BorderSide(color: AppColors.hairline)),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        decoration: const BoxDecoration(
                          color: Color(0xFF1B1B1B),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(_iconFor(exercises[i].targetMuscle),
                            size: 17, color: AppColors.textSecondary),
                      ),
                      const SizedBox(width: 11),
                      Expanded(
                        child: ScriptText(exercises[i].name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.label.copyWith(fontSize: 13.5)),
                      ),
                      const SizedBox(width: 8),
                      ScriptText(l.setsReps(exercises[i].sets, exercises[i].reps),
                          style: AppTypography.subtitle
                              .copyWith(fontSize: 12.5, color: AppColors.textSecondary)),
                    ],
                  ),
                ),
              ),
        ],
      ),
    );
  }

  /// Letter spacing for a label: the Latin tracking when the text runs that
  /// way, none when it is Arabic, because tracking breaks Arabic joining.
  double _tracking(BuildContext context, double latin) =>
      Localizations.localeOf(context).languageCode == 'ar' ? 0 : latin;

  String _weekday(DateTime date) {
    const ar = ['الاثنين', 'الثلاثاء', 'الأربعاء', 'الخميس', 'الجمعة', 'السبت', 'الأحد'];
    const en = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
    final names = Localizations.localeOf(context).languageCode == 'ar' ? ar : en;
    return names[date.weekday - 1];
  }

  /// This week as the coach scheduled it. When he scheduled nothing, the card
  /// says so instead of leaving the page half empty.
  Widget _weekCard() {
    final l = AppLocalizations.of(context);
    final week = _overview?.weekWorkouts ?? const <WeekWorkout>[];
    final arabic = Localizations.localeOf(context).languageCode == 'ar';
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 8),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l.thisWeekLabel,
              style: AppTypography.sectionTitle.copyWith(fontSize: 14, letterSpacing: 0)),
          const SizedBox(height: 8),
          if (week.isEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(l.nothingScheduled,
                  style: AppTypography.subtitle.copyWith(fontSize: 12.5, height: 1.4)),
            )
          else
            for (var i = 0; i < week.length; i++)
              Container(
                padding: const EdgeInsets.symmetric(vertical: 9),
                decoration: BoxDecoration(
                  border: i == 0
                      ? null
                      : const Border(top: BorderSide(color: AppColors.hairline)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ScriptText(week[i].title ?? '',
                              maxLines: 2,
                              style: AppTypography.label.copyWith(fontSize: 13, height: 1.25)),
                          const SizedBox(height: 3),
                          Text(
                              '${_weekday(week[i].date)} · '
                              '${Formatters.dateShort(week[i].date, arabic: arabic)}',
                              style: AppTypography.caption
                                  .copyWith(fontSize: 11.5, color: AppColors.textMuted)),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(week[i].status == 'done' ? l.doneState : l.scheduledState,
                        style: AppTypography.caption.copyWith(
                            fontSize: 11.5,
                            color: week[i].status == 'done'
                                ? AppColors.green
                                : AppColors.textSecondary)),
                  ],
                ),
              ),
        ],
      ),
    );
  }

  /// The coaching sessions he has booked, in the order they come.
  Widget _sessionsCard(List<UpcomingSession> sessions) {
    final l = AppLocalizations.of(context);
    final arabic = Localizations.localeOf(context).languageCode == 'ar';
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 8),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l.nextSessionsLabel,
              style: AppTypography.sectionTitle.copyWith(fontSize: 14, letterSpacing: 0)),
          const SizedBox(height: 8),
          for (var i = 0; i < sessions.length; i++)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 9),
              decoration: BoxDecoration(
                border: i == 0 ? null : const Border(top: BorderSide(color: AppColors.hairline)),
              ),
              // The date sits under the name instead of beside it. A session
              // name can be Arabic in an English screen, and two scripts sharing
              // one line have to fight for the width: the name loses its last
              // letters on a narrow phone. Stacked, the name owns the row.
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 2),
                    child: Icon(Icons.event_available_rounded,
                        size: 16, color: AppColors.textSecondary),
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    // Two lines and no ellipsis: a session name is never cut,
                    // the row grows instead.
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ScriptText(sessions[i].title,
                            maxLines: 2,
                            style: AppTypography.label.copyWith(fontSize: 13, height: 1.25)),
                        const SizedBox(height: 3),
                        Text(
                            '${_weekday(sessions[i].startsAt)} · '
                            '${Formatters.dateShort(sessions[i].startsAt, arabic: arabic)}',
                            style: AppTypography.caption
                                .copyWith(fontSize: 11.5, color: AppColors.textMuted)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  /// The row's icon follows the muscle the exercise names, so a session reads at
  /// a glance. An unknown muscle still gets the neutral weight icon.
  IconData _iconFor(String? muscle) {
    final key = (muscle ?? '').toLowerCase();
    if (key.contains('chest') || key.contains('صدر')) return Icons.fitness_center_rounded;
    if (key.contains('back') || key.contains('lat') || key.contains('ظهر')) {
      return Icons.rowing_rounded;
    }
    if (key.contains('leg') || key.contains('quad') || key.contains('glute') ||
        key.contains('calf') || key.contains('أرجل') || key.contains('ساق')) {
      return Icons.directions_run_rounded;
    }
    if (key.contains('shoulder') || key.contains('delt') || key.contains('كتف')) {
      return Icons.sports_gymnastics_rounded;
    }
    if (key.contains('bicep') || key.contains('tricep') || key.contains('arm') ||
        key.contains('ذراع') || key.contains('عضد')) {
      return Icons.sports_martial_arts_rounded;
    }
    if (key.contains('core') || key.contains('abs') || key.contains('بطن')) {
      return Icons.self_improvement_rounded;
    }
    return Icons.fitness_center_rounded;
  }
}
