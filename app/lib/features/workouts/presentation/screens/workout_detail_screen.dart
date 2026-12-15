import 'package:flutter/material.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';
import '../../../../core/state/controller.dart';
import '../../../../core/ui/widgets/load_states.dart';
import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../data/datasources/api_workout_detail_source.dart';

/// The workout detail page: the session the coach assigned, opened from home.
///
/// Reference: a photo hero with the wordmark and a menu over it, a red eyebrow,
/// a very large condensed headline, FOCUS with the muscles the session trains,
/// the accent VIEW PLAN pill and the day dots, then one card listing the
/// exercises with their sets and reps.
///
/// There is no energy card: the API records no burned calories and this screen
/// will not print a number nobody logged.
class WorkoutDetailScreen extends StatefulWidget {
  const WorkoutDetailScreen({
    super.key,
    required this.assignmentId,
    this.controller,
    this.onViewPlan,
    this.onStart,
    this.onMenu,
    this.photoAsset,
    this.dayIndex = 0,
    this.dayCount = 0,
  });

  final String assignmentId;
  final WorkoutDetailController? controller;
  final VoidCallback? onViewPlan;

  /// Begins the session: the writes go through the API, and the client lands on
  /// the sets themselves.
  final VoidCallback? onStart;
  final VoidCallback? onMenu;

  /// A photo bundled with the app, for a build with no network (a golden).
  final String? photoAsset;

  /// Where this session sits in the week, for the dots under the button.
  final int dayIndex;
  final int dayCount;

  @override
  State<WorkoutDetailScreen> createState() => _WorkoutDetailScreenState();
}

class WorkoutDetailController extends Controller {
  WorkoutDetailController(this._source, this.assignmentId);

  final ApiWorkoutDetailSource? _source;
  final String assignmentId;

  WorkoutDetail? _detail;
  WorkoutDetail? get detail => _detail;
  bool get isDemo => _source == null;

  Future<void> load() async {
    final source = _source;
    if (source == null) return;
    await run(() async {
      _detail = await source.load(assignmentId);
    });
  }
}

class _WorkoutDetailScreenState extends State<WorkoutDetailScreen> {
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

  WorkoutDetail? get _detail => widget.controller?.detail;

  Widget _body() {
    final l = AppLocalizations.of(context);
    final controller = widget.controller;
    final detail = _detail;
    if (controller != null && detail == null) {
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
                    Text(l.workoutFailed, textAlign: TextAlign.center),
                    const SizedBox(height: 14),
                    TextButton(onPressed: controller.load, child: Text(l.retry)),
                  ],
                ),
              ),
            ),
          ),
        );
      }
      // A read that finished with nothing is not a read that is still running.
      // A client whose coach has sent nothing yet gets a sentence and a way to
      // try again, never a spinner that never stops.
      if (controller.busy) {
        return const Scaffold(
          backgroundColor: AppColors.background,
          body: Center(child: CircularProgressIndicator(color: AppColors.red)),
        );
      }
      return Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: Center(
            child: EmptyState(
              icon: Icons.event_note_outlined,
              title: AppLocalizations.of(context).workoutGone,
              body: AppLocalizations.of(context).nothingScheduled,
              action: TextButton(
                onPressed: controller.load,
                child: Text(AppLocalizations.of(context).retry,
                    style: AppTypography.label.copyWith(fontSize: 13, color: AppColors.red)),
              ),
            ),
          ),
        ),
      );
    }
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SingleChildScrollView(
        padding: EdgeInsets.zero,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _hero(detail),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: _exercisesCard(detail),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
              child: SizedBox(
                height: 50,
                width: double.infinity,
                child: ElevatedButton(
                  // Nothing to start when the page has no session behind it.
                  onPressed: widget.onStart,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.red,
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: Text(l.startSession,
                      style: AppTypography.label
                          .copyWith(fontSize: 14.5, fontWeight: FontWeight.w700, letterSpacing: 0.6)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _hero(WorkoutDetail? detail) {
    final l = AppLocalizations.of(context);
    final focus = detail?.focus ?? const <String>[];
    return SizedBox(
      height: 470,
      width: double.infinity,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned.fill(
            child: ClipRect(
              child: Transform.scale(
                scale: 1.1,
                child: widget.photoAsset != null
                    ? Image.asset(widget.photoAsset!,
                        fit: BoxFit.cover, alignment: Alignment.topCenter)
                    : Image.asset('assets/images/hero_workout_plan.jpg',
                        fit: BoxFit.cover, alignment: Alignment.topCenter),
              ),
            ),
          ),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0x66050505), Color(0x33050505), Color(0xF2050505)],
                stops: [0, 0.35, 1],
              ),
            ),
          ),
          Positioned(
            top: 12,
            left: 16,
            child: Text('FIT CLUB',
                style: AppTypography.label.copyWith(
                    fontSize: 12.5,
                    letterSpacing: 3,
                    fontWeight: FontWeight.w800,
                    color: AppColors.red)),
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
            left: 18,
            right: 18,
            bottom: 18,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l.workoutPlanLabel,
                    style: AppTypography.label.copyWith(
                        fontSize: 10.5,
                        letterSpacing: _tracking(context, 2.4),
                        fontWeight: FontWeight.w700,
                        color: AppColors.red)),
                const SizedBox(height: 8),
                // The reference sets the headline in two lines of condensed
                // type; the session's own name decides where it breaks.
                ScriptText(detail?.title ?? l.restDay,
                    maxLines: 2,
                    style: AppTypography.heroTitle.copyWith(fontSize: 40, height: 1.0)),
                if (focus.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  Text(l.focusLabel,
                      style: AppTypography.label.copyWith(
                          fontSize: 10.5,
                          letterSpacing: _tracking(context, 2.4),
                          fontWeight: FontWeight.w700,
                          color: Colors.white)),
                  const SizedBox(height: 5),
                  ScriptText(focus.join(', ').toUpperCase(),
                      maxLines: 2,
                      style: AppTypography.label.copyWith(
                          fontSize: 12.5, letterSpacing: 0, color: Colors.white)),
                ],
                const SizedBox(height: 16),
                Row(
                  children: [
                    GestureDetector(
                      onTap: widget.onViewPlan,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
                        decoration: BoxDecoration(
                          color: AppColors.red,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(l.viewPlan,
                                style: AppTypography.button
                                    .copyWith(fontSize: 12.5, letterSpacing: 0.4)),
                            const SizedBox(width: 8),
                            const Icon(Icons.arrow_forward_rounded,
                                size: 16, color: Colors.white),
                          ],
                        ),
                      ),
                    ),
                    const Spacer(),
                    if (widget.dayCount > 1) _dots(),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// One dot per day the coach scheduled, the open one filled.
  Widget _dots() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < widget.dayCount; i++)
          Container(
            width: i == widget.dayIndex ? 16 : 6,
            height: 6,
            margin: const EdgeInsets.only(left: 4),
            decoration: BoxDecoration(
              color: i == widget.dayIndex ? AppColors.red : const Color(0x66FFFFFF),
              borderRadius: BorderRadius.circular(3),
            ),
          ),
      ],
    );
  }

  Widget _exercisesCard(WorkoutDetail? detail) {
    final l = AppLocalizations.of(context);
    final exercises = detail?.exercises ?? const <DetailExercise>[];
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
          Text(l.todaysWorkout,
              style: AppTypography.sectionTitle.copyWith(fontSize: 13, letterSpacing: 0.4)),
          const SizedBox(height: 6),
          if (exercises.isEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 10, top: 4),
              child: Text(l.sessionEmptyBody,
                  style: AppTypography.subtitle.copyWith(fontSize: 12.5, height: 1.4)),
            )
          else
            for (var i = 0; i < exercises.length; i++)
              Container(
                padding: const EdgeInsets.symmetric(vertical: 11),
                decoration: BoxDecoration(
                  border: i == 0
                      ? null
                      : const Border(top: BorderSide(color: AppColors.hairline)),
                ),
                child: Row(
                  children: [
                    Icon(_iconFor(exercises[i].targetMuscle),
                        size: 17, color: AppColors.textSecondary),
                    const SizedBox(width: 12),
                    // The name takes the width it needs; the prescription sits
                    // under it rather than squeezing it to an ellipsis.
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ScriptText(exercises[i].name,
                              maxLines: 2,
                              style: AppTypography.label.copyWith(fontSize: 13, height: 1.2)),
                          const SizedBox(height: 3),
                          // The prescription as the coach wrote it: sets, reps,
                          // and the load to put on the bar when he set one.
                          ScriptText(
                              exercises[i].targetWeightKg == null
                                  ? l.setsRepsFull(exercises[i].sets, exercises[i].reps)
                                  : '${l.setsRepsFull(exercises[i].sets, exercises[i].reps)} · '
                                      '${_weight(exercises[i].targetWeightKg!)} ${l.kgUnit}',
                              style: AppTypography.caption.copyWith(
                                  fontSize: 11.5, color: AppColors.textSecondary)),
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

  /// 40 rather than 40.0, and 42.5 kept as it is.
  static String _weight(double kg) =>
      kg == kg.roundToDouble() ? '${kg.round()}' : kg.toStringAsFixed(1);

  double _tracking(BuildContext context, double latin) =>
      Localizations.localeOf(context).languageCode == 'ar' ? 0 : latin;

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
