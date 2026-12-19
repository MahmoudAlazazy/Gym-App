import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';
import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/di/service_locator.dart';
import '../../../../core/ui/widgets/coach_photo.dart';
import '../../../../core/ui/widgets/forward_arrow.dart';
import '../../../../core/ui/widgets/load_states.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../../../core/ui/widgets/user_avatar.dart';
import '../../data/water_reminder.dart';
import '../widgets/water_tracker.dart';
import '../../../notifications/presentation/notifications_controller.dart';
import '../../../notifications/presentation/widgets/notification_bell.dart';
import '../../domain/energy_estimate.dart';
import '../../../nutrition/domain/nutrition_plan.dart';
import '../../../nutrition/presentation/food_pick.dart';
import '../../../nutrition/presentation/nutrition_plan_screen.dart';
import '../../domain/entities/home_overview.dart';
import '../home_cubit.dart';
import '../../../nutrition/di/nutrition_module.dart';
import '../../../nutrition/presentation/nutrition_plan_cubit.dart';
import '../../../nutrition/domain/usecases/nutrition_usecases.dart';
import '../../di/water_module.dart';
import '../water_cubit.dart';

/// Reference: "Home" - greeting header, coach card with a Message button,
/// today's workout row, weekly progress (donut + two stats) and the tab bar.
///
/// Every value on it comes from [HomeOverview]. With no controller the screen
/// runs on [_demoOverview] and says nothing was loaded; with one, the numbers
/// are the client's own.
class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    this.controller,
    this.onTab,
    this.notifications,
    this.onNotifications,
    this.showTabBar = true,
    this.onOpenToday,
    this.onMessageCoach,
    this.onOpenCoaches,
    this.waterController,
    this.nutritionPlanLoader,
    this.waterReminder,
  });

  final HomeCubit? controller;

  /// The tab bar is navigation, not decoration: 0 home, 1 plan, 2 progress,
  /// 3 chat, 4 profile. Null in a golden, where nothing is tapped.
  final void Function(int index)? onTab;

  /// False when the screen sits inside [RootShell], which draws the one bar
  /// every root tab shares.
  final bool showTabBar;

  /// The bell's count. Null in a golden, where there is no backend.
  final NotificationsController? notifications;
  final VoidCallback? onNotifications;

  /// Opens today's workout. Null in a golden, where nothing is tapped.
  final void Function(String assignmentId)? onOpenToday;

  /// The nutrition plan read, so a capture or a test can hand the screen the
  /// plan without the app's locator. Null means the app's own repository.

  /// Today's water, so a capture or a test can hand the card its own read and
  /// write. Null means the app's own repository.

  /// The phone's water reminders. Null where there is no notification surface,
  /// such as a golden.
  /// The plan the nutrition card summarises. Null asks the container, which is
  /// what the app does; a capture hands in its own reader.
  final LoadNutritionPlan? nutritionPlanLoader;

  /// The water card's cubit, for a capture that hands in its own.
  final WaterCubit? waterController;
  final WaterReminder? waterReminder;

  /// Opens the conversation with the coach. Null in a golden.
  final VoidCallback? onMessageCoach;

  /// The way out to the full list of coaches, and the way a client without a
  /// coach finds one.
  final VoidCallback? onOpenCoaches;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

/// What the screen shows when there is no backend: the reference's own numbers,
/// with the calories worked out by the same function the real screen uses, from
/// a demo session of four sets over 45 minutes at 78 kg, so no number on it is a
/// constant someone typed.
HomeOverview _demoOverview(BuildContext context) {
  final l = AppLocalizations.of(context);
  return HomeOverview(
    firstName: 'Mahmoud',
    coach: CoachSummary(
        id: 'demo-coach', name: 'Ahmed Khaled', headline: l.demoCoachHeadline),
    today: TodayWorkout(
      assignmentId: 'demo-assignment',
      workoutId: 'demo-push',
      title: l.demoPushDay,
      durationMinutes: 45,
      exerciseCount: 4,
    ),
    progress: WeeklyProgress(
      completedDays: 4,
      targetDays: 5,
      streakDays: 12,
      caloriesKcal: estimateKcal(
        bodyKg: 78,
        window: const Duration(minutes: 45),
        sets: List<SetEffort>.filled(4, const SetEffort(met: 5)),
      ),
    ),
  );
}

class _HomeScreenState extends State<HomeScreen> {
  /// One read per visit: the plan is the coach's, and it does not change while
  /// the client is looking at the dashboard.
  Future<NutritionPlan?>? _planFuture;
  @override
  void initState() {
    super.initState();
    final controller = widget.controller;
    if (controller != null && !controller.isDemo) {
      // Do not emit while this State is still mounting: load() sets busy at
      // once, and a state emitted during initState rebuilds a widget that is
      // not built yet.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) controller.load();
      });
    }
  }

  HomeOverview get _view =>
      widget.controller?.overview ?? _demoOverview(context);

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    if (controller == null) return _body(context);
    return BlocBuilder<HomeCubit, HomeState>(
      bloc: controller,
      builder: (context, _) => _body(context),
    );
  }

  Widget _body(BuildContext context) {
    // A real controller with no overview means the read has not landed yet or
    // failed. The demo overview must not stand in for it: it carries a coach, a
    // workout and a calorie figure that are nobody's, and the client cannot tell
    // them from his own.
    final controller = widget.controller;
    if (controller != null &&
        !controller.isDemo &&
        controller.overview == null) {
      final failed = controller.failure != null;
      return Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: Center(
            child: failed
                ? LoadErrorState(
                    title: AppLocalizations.of(context).loadErrorTitle,
                    message: AppLocalizations.of(context).loadErrorBody,
                    retryLabel: AppLocalizations.of(context).retry,
                    onRetry: controller.busy ? null : controller.load,
                  )
                : controller.busy
                    ? const SizedBox(
                        width: 26,
                        height: 26,
                        child: CircularProgressIndicator(
                            strokeWidth: 2.5, color: AppColors.red),
                      )
                    // Finished, and still nothing: an account with no programme
                    // yet reads that, instead of a spinner that never stops.
                    : EmptyState(
                        icon: Icons.event_note_outlined,
                        title: AppLocalizations.of(context).noProgramYet,
                        body: AppLocalizations.of(context).nothingScheduled,
                        action: TextButton(
                          onPressed: controller.load,
                          child: Text(AppLocalizations.of(context).retry,
                              style: AppTypography.label.copyWith(
                                  fontSize: 13, color: AppColors.red)),
                        ),
                      ),
          ),
        ),
      );
    }
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              // The status bar plus the design's own gap, with a floor so a
              // render with no inset still shows the breathing room he drew.
              // The last 84 is the floating button's room at the end of the list.
              padding: EdgeInsets.fromLTRB(12,
                  math.max(44, MediaQuery.of(context).padding.top + 8), 12, 84),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // A read that failed is not a quiet day: without this the
                  // screen shows an empty week and no workout, which reads as
                  // "you have nothing today" when the app never reached the
                  // server.
                  if (widget.controller?.failure != null)
                    _failureBanner(context),
                  _header(),
                  const SizedBox(height: 26),
                  _coachCard(context),
                  const SizedBox(height: 22),
                  _sectionTitle(AppLocalizations.of(context).homeTodayWorkout),
                  const SizedBox(height: 12),
                  _workoutRow(context),
                  _nutritionCard(context),
                  const SizedBox(height: 26),
                  _sectionTitle(
                      AppLocalizations.of(context).homeWeeklyProgress),
                  const SizedBox(height: 14),
                  _progressRow(),
                  const SizedBox(height: 26),
                  _sectionTitle(AppLocalizations.of(context).waterTitle),
                  const SizedBox(height: 14),
                  WaterTrackerCard(
                      controller: widget.waterController ??
                          waterCubitFrom(waterContainer),
                      reminder:
                          widget.waterReminder ?? ServiceLocator.waterReminder),
                ],
              ),
            ),
          ),
          if (widget.showTabBar) _tabBar(),
        ],
      ),
    );
  }

  /// What went wrong, and the one thing that can fix it.
  Widget _failureBanner(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.red.withOpacity(0.5)),
      ),
      child: Row(
        children: [
          const Icon(Icons.cloud_off_rounded, size: 18, color: AppColors.red),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(t.loadErrorTitle,
                    style: AppTypography.caption.copyWith(
                        fontSize: 12.5, color: AppColors.textPrimary)),
                const SizedBox(height: 2),
                Text(t.loadErrorBody,
                    style: AppTypography.caption
                        .copyWith(fontSize: 11.5, color: AppColors.textDim)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: widget.controller?.busy ?? false
                ? null
                : () => widget.controller?.load(),
            child: Text(t.retry,
                style: AppTypography.caption
                    .copyWith(fontSize: 12, color: AppColors.gold)),
          ),
        ],
      ),
    );
  }

  Widget _header() {
    return Row(
      children: [
        // His own photo, or his initial. A bundled stranger's face on every
        // account was the most visible wrong thing on the screen.
        UserAvatar(name: _view.firstName, photoUrl: _view.avatarUrl, size: 42),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(AppLocalizations.of(context).welcomeBack,
                style: AppTypography.subtitle.copyWith(fontSize: 11.5)),
            const SizedBox(height: 1),
            Text(
              _view.firstName ?? 'there',
              style: AppTypography.title
                  .copyWith(fontSize: 16, letterSpacing: -0.2),
            ),
          ],
        ),
        const Spacer(),
        NotificationBell(
            controller: widget.notifications, onTap: widget.onNotifications),
      ],
    );
  }

  /// The coach's own photo when he has one, the default coach artwork when he
  /// has not, and his initial when even that fails to load. The bundled artwork
  /// stays for the demo build, where there is no coach at all.
  Widget _coachPhoto() {
    if (widget.controller == null) {
      return Image.asset('assets/images/home_coach.jpg',
          fit: BoxFit.cover, alignment: Alignment.centerLeft);
    }
    // No coach means no portrait: the card says he has none instead of showing
    // a stranger's face.
    if (_view.coach == null) return _coachInitials();
    return CoachPhoto(
      url: _view.coach?.avatarUrl,
      alignment: Alignment.centerLeft,
      fallback: _coachInitials(),
    );
  }

  Widget _coachInitials() => ColoredBox(
        color: AppColors.surfaceRaised,
        child: Center(child: UserAvatar(name: _view.coach?.name, size: 92)),
      );

  /// Today's nutrition plan, as the coach sent it. The card is the client's
  /// way in: it says what the day totals and how many meals are ticked, and it
  /// opens the plan meal by meal.
  Widget _nutritionCard(BuildContext context) {
    final load = widget.nutritionPlanLoader ??
        (nutritionContainer.isRegistered<LoadNutritionPlan>()
            ? nutritionContainer<LoadNutritionPlan>()
            : null);
    if (load == null) return const SizedBox.shrink();
    final t = AppLocalizations.of(context);
    final future = _planFuture ??= load().then((result) => result.valueOrNull);
    // The gap belongs to the card, not to the page: with no plan there is
    // nothing to space out, and the dashboard keeps the layout it had.
    return Padding(
      padding: const EdgeInsets.only(top: 22),
      child: FutureBuilder<NutritionPlan?>(
        future: future,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done)
            return const SizedBox.shrink();
          final plan = snapshot.data;
          if (plan == null) return const SizedBox.shrink();
          final eaten = plan.eatenCount;
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => NutritionPlanScreen(
                  controller: nutritionContainer<NutritionPlanCubit>(),
                  pickReplacement: () => pickFoodReplacement(context),
                ),
              ),
            ),
            child: Container(
              padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.hairline),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(t.homeNutritionTitle,
                            style: AppTypography.title.copyWith(fontSize: 16)),
                        const SizedBox(height: 4),
                        Text(
                          '${plan.kcal.round()} ${t.homeNutritionKcal} · $eaten/${plan.meals.length}',
                          style: AppTypography.caption
                              .copyWith(color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                  ),
                  const ForwardArrow(),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _coachCard(BuildContext context) {
    return Container(
      height: 200,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.hairline),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned(
            left: 0,
            top: 0,
            bottom: 0,
            width: 210,
            child: _coachPhoto(),
          ),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                // The scrim is fully opaque before the photo ends, so the
                // photo has no visible edge: it dissolves into the card.
                colors: [
                  Color(0x00000000),
                  Color(0xE6050505),
                  AppColors.surface,
                  AppColors.surface,
                ],
                stops: [0.12, 0.52, 0.70, 1],
              ),
            ),
          ),
          Positioned(
            right: 16,
            top: 58,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  _view.coach?.name ??
                      AppLocalizations.of(context).homeNoCoachYet,
                  style: AppTypography.title
                      .copyWith(fontSize: 18, letterSpacing: -0.3),
                ),
                const SizedBox(height: 4),
                Text(
                  _view.coach?.headline ??
                      AppLocalizations.of(context).homeFindCoach,
                  style: AppTypography.subtitle.copyWith(fontSize: 12),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: 108,
                  height: 30,
                  child: ElevatedButton(
                    // Message the coach opens the conversation; with nowhere
                    // to go the button is off, not live and empty.
                    onPressed: widget.onMessageCoach,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.red,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                    ),
                    child: Text(AppLocalizations.of(context).messageWord,
                        style: AppTypography.label.copyWith(
                            fontSize: 11.5, fontWeight: FontWeight.w700)),
                  ),
                ),
                const SizedBox(height: 4),
                GestureDetector(
                  onTap: widget.onOpenCoaches,
                  behavior: HitTestBehavior.opaque,
                  child: Padding(
                    padding:
                        const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
                    child: Text(
                      AppLocalizations.of(context).allCoaches,
                      style: AppTypography.label.copyWith(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.red,
                        decoration: TextDecoration.underline,
                        decorationColor: AppColors.red,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// "45 min • 4 exercises", leaving out whatever is not known. The words and
  /// their order come from the language: Arabic reads "45 دقيقة · 4 تمارين".
  String _todaySummary() {
    final l = AppLocalizations.of(context);
    final today = _view.today;
    if (today == null) return l.homeNothingToday;
    final minutes = today.durationMinutes;
    final exercises = today.exerciseCount;
    if (minutes == null && exercises <= 0) return l.homeSessionToCome;
    if (minutes == null) return l.homeExercisesOnly(exercises);
    if (exercises <= 0) return l.homeMinutesOnly(minutes);
    return l.homeFactLine(minutes, exercises);
  }

  /// The ring's own number, or a dash when there is no weekly target to divide
  /// by: a percentage of nothing is not a number worth showing.
  String _percentLabel() {
    final fraction = _view.progress.fraction;
    if (fraction == null) return '--';
    return '${(fraction * 100).round()}%';
  }

  /// The week's active energy, or a plain "not tracked" when nothing was
  /// logged: the tile never shows a number the data does not support.
  Widget _sectionTitle(String text) {
    return Row(
      children: [
        ScriptText(text,
            style: AppTypography.title
                .copyWith(fontSize: 16, letterSpacing: -0.2)),
        const SizedBox(width: 14),
        const Expanded(child: Divider(color: AppColors.hairline, height: 1)),
      ],
    );
  }

  Widget _workoutRow(BuildContext context) {
    return Container(
      height: 73,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.hairline),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Image.asset('assets/images/thumb_push.jpg',
                width: 56, height: 57, fit: BoxFit.cover),
          ),
          // A few pixels less on the photo and the gap: the session name fits
          // on one line at this width, and two lines stay there for longer ones.
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Two lines, and the meta line stays under the title rather
                // than beside it: a session name is not squeezed to fit a button.
                ScriptText(
                  _view.today?.title ??
                      AppLocalizations.of(context).homeRestDay,
                  style: AppTypography.title
                      .copyWith(fontSize: 13.5, letterSpacing: 0, height: 1.2),
                  maxLines: 2,
                ),
                const SizedBox(height: 3),
                Text(_todaySummary(),
                    style: AppTypography.subtitle.copyWith(fontSize: 11.5)),
              ],
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 58,
            height: 25,
            child: ElevatedButton(
              // Start today's session. With no destination the button is off,
              // not a live control that does nothing.
              onPressed: _view.today == null
                  ? null
                  : () => widget.onOpenToday?.call(_view.today!.assignmentId),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.red,
                elevation: 0,
                padding: EdgeInsets.zero,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8)),
              ),
              child: Text(AppLocalizations.of(context).startWord,
                  style: AppTypography.label
                      .copyWith(fontSize: 13, fontWeight: FontWeight.w700)),
            ),
          ),
          const SizedBox(width: 6),
        ],
      ),
    );
  }

  Widget _progressRow() {
    return SizedBox(
      height: 135,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.hairline),
              ),
              child: Center(
                child: SizedBox(
                  width: 104,
                  height: 104,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      CustomPaint(
                        size: const Size(104, 104),
                        painter: _DonutPainter(
                            progress: _view.progress.fraction ?? 0),
                      ),
                      Text(
                        _percentLabel(),
                        style: AppTypography.title
                            .copyWith(fontSize: 22, letterSpacing: -0.5),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 9),
          Expanded(
            // The streak is the only figure here with data behind it. The API
            // records no burned calories, so that card is left out rather than
            // showing a number nobody logged.
            child: _statCard(
              Icons.calendar_today_rounded,
              AppLocalizations.of(context).homeStreak,
              AppLocalizations.of(context)
                  .homeDaysValue(_view.progress.streakDays),
            ),
          ),
        ],
      ),
    );
  }

  Widget _statCard(IconData icon, String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.hairline),
      ),
      child: Row(
        children: [
          Icon(icon, size: 22, color: AppColors.red),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: AppTypography.subtitle.copyWith(fontSize: 10.5),
                    maxLines: 2),
                Text(value,
                    style: AppTypography.title
                        .copyWith(fontSize: 14.5, letterSpacing: -0.2)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _tabBar() {
    final l = AppLocalizations.of(context);
    final items = <(IconData, String)>[
      (Icons.home_rounded, l.navHome),
      (Icons.assignment_outlined, l.navPlans),
      (Icons.bar_chart_rounded, l.navProgress),
      (Icons.chat_bubble_outline_rounded, l.navChat),
      (Icons.person_outline_rounded, l.navProfile),
    ];
    return Container(
      height: 70,
      decoration: const BoxDecoration(
        color: Color(0xFF0A0A0A),
        border: Border(top: BorderSide(color: AppColors.hairline)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          for (var i = 0; i < items.length; i++)
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: widget.onTab == null ? null : () => widget.onTab!(i),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(items[i].$1,
                      size: 24,
                      color: i == 0 ? AppColors.red : AppColors.textSecondary),
                  const SizedBox(height: 4),
                  Text(
                    items[i].$2,
                    style: AppTypography.navLabel.copyWith(
                      fontSize: 9.5,
                      color: i == 0 ? AppColors.red : AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _DonutPainter extends CustomPainter {
  const _DonutPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 6;
    final track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 13
      ..color = AppColors.lineFaint;
    canvas.drawCircle(center, radius, track);

    final arc = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 13
      ..strokeCap = StrokeCap.round
      ..color = AppColors.red;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      2 * math.pi * progress,
      false,
      arc,
    );
  }

  @override
  bool shouldRepaint(_DonutPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
