import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';
import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../domain/repositories/training_session.dart';
import '../../data/rest_preference.dart';
import '../widgets/exercise_title.dart';
import '../../data/rest_alarm.dart';
import '../rest_timer_controller.dart';
import '../widgets/exercise_detail_body.dart';
import '../widgets/exercise_detail_parts.dart';
import '../widgets/session_exercise_card.dart';

/// Exercise detail — the video, the coach's sets for it, the muscles it works
/// and how to do it.
///
/// Opened from the catalogue it is reference material. Opened from a plan it
/// carries the assignment with it, so the same card the live session draws sits
/// under the video, its ticks write the set log, and the rest timer and Finish
/// stay pinned at the bottom.
class ExerciseDetailScreen extends StatefulWidget {
  const ExerciseDetailScreen({
    super.key,
    required this.name,
    this.mediaUrl,
    this.mediaClipUrl,
    this.bodyPart,
    this.equipment,
    this.instructions = const [],
    this.setsReps,
    this.targetMuscle,
    this.secondaryMuscles = const [],
    this.assignmentId,
    this.restPreference = const RestPreference(),
    this.workoutExerciseId,
    this.sets = 0,
    this.reps = '',
    this.targetWeightKg,
    this.restSeconds = 90,
    this.sessionSource,
    this.onAddToSession,
    this.onFinished,
    this.clock,
    this.restAlarm,
  });

  final String name;

  /// The catalogue's still and its three-second clip, as full URLs.
  final String? mediaUrl;
  final String? mediaClipUrl;

  final String? bodyPart;
  final String? equipment;
  final List<String> instructions;
  final String? setsReps;

  /// The catalogue's own muscle words for this exercise ("quads", "glutes").
  /// They drive the body map; anything the diagram does not know is ignored.
  final String? targetMuscle;
  final List<String> secondaryMuscles;

  /// The assignment this exercise belongs to, when the page was opened from a
  /// plan. Null in the catalogue, where there is nothing to log against.
  final String? assignmentId;

  /// Where the rest length he picked is remembered.
  final RestPreference restPreference;

  /// The `workout_exercises` row the set logs are written against.
  final String? workoutExerciseId;

  /// Where the ticks and the set logs go. Null in a golden or a build with no
  /// network, where the page shows its state and claims nothing was logged.
  final TrainingSession? sessionSource;

  /// Opens the session builder with this exercise in it. Null where there is
  /// nowhere to add it, and then the button is not drawn.
  final VoidCallback? onAddToSession;

  /// The wall clock, replaceable so a test can move time forward instead of
  /// waiting two minutes for a rest to end.
  final DateTime Function()? clock;

  /// The notification that ends the rest when the app is in the background.
  final RestAlarm? restAlarm;

  /// What the coach prescribed. Zero sets means "no prescription here".
  final int sets;
  final String reps;
  final double? targetWeightKg;
  final int restSeconds;

  /// Called after Finish workout, so the plan can refresh itself.
  final VoidCallback? onFinished;

  @override
  State<ExerciseDetailScreen> createState() => _ExerciseDetailScreenState();
}

class _ExerciseDetailScreenState extends State<ExerciseDetailScreen> {
  LoggedExercise? _exercise;

  /// The rest between sets: its length, what is left of it, and the tick that
  /// keeps the clock honest. It reads the wall clock, never the tick count, so a
  /// locked screen or a dropped frame leaves the number correct.
  /// Bumped when a set or a status changes, so the page redraws without
  /// setState.
  final _revision = ValueNotifier<int>(0);

  void _redraw() => _revision.value = _revision.value + 1;

  late final RestTimerController _rest = RestTimerController(
    now: _now,
    onScheduleAlarm: _scheduleAlarm,
    onCancelAlarm: () =>
        unawaited(widget.restAlarm?.cancel() ?? Future<void>.value()),
    onRing: _ring,
  );
  bool _started = false;

  /// A rest length he chose for this exercise, kept on the device so the next
  /// set rests for it too. The coach's prescription on the server is his own and
  /// is not rewritten from here.
  bool get _inSession =>
      widget.assignmentId != null && widget.assignmentId!.isNotEmpty;

  /// The catalogue stores names lowercase; the page shows them title-cased, as
  /// the previews had them. Arabic has no case, so it is left alone.
  String get _name => ScriptText.isLatin(widget.name)
      ? displayExerciseName(widget.name)
      : widget.name;

  @override
  void initState() {
    super.initState();
    if (widget.sets > 0) {
      _exercise = LoggedExercise(
        name: _name,
        workoutExerciseId: widget.workoutExerciseId,
        sets: widget.sets,
        reps: widget.reps,
        restSeconds: widget.restSeconds,
        targetWeightKg: widget.targetWeightKg,
      );
      unawaited(_loadSavedRest());
    }
  }

  @override
  void dispose() {
    _rest.dispose();
    _revision.dispose();
    unawaited(widget.restAlarm?.cancel() ?? Future<void>.value());
    super.dispose();
  }

  /// The session begins with the first set he ticks. There is no start button
  /// on the plan any more, and starting is idempotent on the API, so a session
  /// already in progress stays in progress.
  Future<void> _begin() async {
    if (_started) return;
    final source = widget.sessionSource;
    final assignment = widget.assignmentId;
    if (source == null || assignment == null) return;
    _started = true;
    try {
      await source.start(assignment);
    } catch (_) {
      // Not fatal: the set log is the record, and the next tick tries again.
      _started = false;
    }
  }

  Future<void> _writeSet(LoggedExercise exercise, SetEntry entry) async {
    final source = widget.sessionSource;
    final assignment = widget.assignmentId;
    if (source == null || assignment == null) return;
    await _begin();
    // A set opened from a path that carries no workout_exercise id cannot be
    // written: the API keys the row by it and answers 400 to an empty string.
    // Sending it anyway lost the set and blamed the network, so the request is
    // not sent and the screen says the same thing it says for a failed write.
    final exerciseId = exercise.workoutExerciseId;
    if (exerciseId == null || exerciseId.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(AppLocalizations.of(context).saveThatFailed),
        backgroundColor: AppColors.surfaceCard,
      ));
      return;
    }
    try {
      await source.logSet(
        assignmentId: assignment,
        exerciseId: exerciseId,
        setNumber: entry.setNumber,
        reps: int.tryParse(exercise.reps),
        weightKg: entry.weightKg,
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(AppLocalizations.of(context).saveThatFailed),
        backgroundColor: AppColors.surfaceCard,
      ));
    }
  }

  Future<void> _writeStatus(LoggedExercise exercise) async {
    final source = widget.sessionSource;
    final assignment = widget.assignmentId;
    if (source == null ||
        assignment == null ||
        exercise.workoutExerciseId == null) return;
    try {
      await source.setExerciseStatus(
        assignmentId: assignment,
        exerciseId: exercise.workoutExerciseId!,
        status: exercise.status.name,
      );
    } catch (_) {
      // The set logs are the record; a status write that fails does not lose them.
    }
  }

  void _startRest(LoggedExercise exercise) {
    _rest.begin(exercise.restSeconds);
  }

  DateTime _now() => (widget.clock ?? DateTime.now)();

  /// Schedules the notification that will speak on a lock screen. Its words come
  /// from the language table, so they are written here and not in the timer.
  void _scheduleAlarm(DateTime endsAt) {
    final alarm = widget.restAlarm;
    if (alarm == null) return;
    final l = AppLocalizations.of(context);
    unawaited(alarm.schedule(endsAt,
        title: l.restFinishedTitle, body: l.restFinishedBody));
  }

  /// The bell at the end of a rest: a sound, a buzz, and a line in the log so
  /// the fact that it rang is a record rather than a guess.
  void _ring() {
    if (kDebugMode) debugPrint('[rest] finished after ${_rest.restTotal}s');
    unawaited(widget.restAlarm?.cancel() ?? Future<void>.value());
    unawaited(SystemSound.play(SystemSoundType.alert));
    unawaited(HapticFeedback.vibrate());
    unawaited(Future<void>.delayed(const Duration(milliseconds: 350), () {
      if (mounted) unawaited(HapticFeedback.heavyImpact());
    }));
  }

  /// A rest length he picks replaces the one running, and is remembered for the
  /// next set of this exercise.
  void _setRestLength(int seconds) {
    _rest.chooseLength(seconds, remember: (length) {
      final exercise = _exercise;
      if (exercise == null) return;
      exercise.restSeconds = length;
      _redraw();
      final id = exercise.workoutExerciseId;
      if (id != null && id.isNotEmpty) {
        unawaited(widget.restPreference.write(id, length));
      }
    });
  }

  void _nudgeRest(int delta) =>
      _rest.nudge(delta, fallbackSeconds: widget.restSeconds);

  Future<void> _loadSavedRest() async {
    final id = _exercise?.workoutExerciseId;
    if (id == null || id.isEmpty) return;
    final saved = await widget.restPreference.read(id);
    if (saved == null || !mounted) return;
    _exercise?.restSeconds = saved;
    _rest.adopt(saved);
  }

  /// Finish workout ends the session: the assignment is marked done, he is told
  /// it is saved, and the plan behind this page reloads with it closed.
  Future<void> _finish() async {
    final source = widget.sessionSource;
    final assignment = widget.assignmentId;
    if (source != null && assignment != null) {
      try {
        await source.complete(assignment);
      } catch (_) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(AppLocalizations.of(context).sessionFinishFailed),
          backgroundColor: AppColors.surfaceCard,
        ));
        return;
      }
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          backgroundColor: AppColors.surface,
          title: Text(AppLocalizations.of(context).sessionSavedTitle,
              style: AppTypography.title.copyWith(fontSize: 17)),
          content: Text(AppLocalizations.of(context).sessionSavedBody,
              style:
                  AppTypography.subtitle.copyWith(fontSize: 13, height: 1.4)),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(AppLocalizations.of(context).doneWord,
                  style: AppTypography.label
                      .copyWith(fontSize: 13, color: AppColors.red)),
            ),
          ],
        ),
      );
    }
    if (!mounted) return;
    widget.onFinished?.call();
    unawaited(Navigator.of(context).maybePop(true));
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([_rest, _revision]),
      builder: (context, _) => _page(context),
    );
  }

  Widget _page(BuildContext context) {
    final l = AppLocalizations.of(context);
    final exercise = _exercise;
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ExerciseDetailBody(
                l: l,
                mediaUrl: widget.mediaUrl,
                mediaClipUrl: widget.mediaClipUrl,
                exercise: exercise,
                name: _name,
                setsReps: widget.setsReps,
                bodyPart: widget.bodyPart,
                equipment: widget.equipment,
                targetMuscle: widget.targetMuscle,
                secondaryMuscles: widget.secondaryMuscles,
                instructions: widget.instructions,
                inSession: _inSession,
                onSetTapped: (entry) {
                  final ex = _exercise;
                  if (ex == null) return;
                  entry.done = !entry.done;
                  if (ex.doneSets == ex.sets) {
                    ex.status = LogStatus.done;
                  } else if (ex.status == LogStatus.done) {
                    ex.status = LogStatus.pending;
                  }
                  _redraw();
                  _writeSet(ex, entry);
                  if (entry.done) {
                    _writeStatus(ex);
                    _startRest(ex);
                  }
                },
                onSkipTapped: () {
                  final ex = _exercise;
                  if (ex == null) return;
                  ex.status = ex.status == LogStatus.skipped
                      ? LogStatus.pending
                      : LogStatus.skipped;
                  _redraw();
                  _writeStatus(ex);
                },
                onWeightChanged: (entry, weight) => entry.weightKg = weight,
              ),
            ),
            if (_inSession) _bottomBar(l),
            if (!_inSession && widget.onAddToSession != null)
              AddToSessionBar(l: l, onAdd: widget.onAddToSession),
          ],
        ),
      ),
    );
  }

  /// Adds this movement to a session he is building. Only drawn where there is
  /// somewhere to add it: a session screen is already one.
  static String _clockOf(int seconds) =>
      '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';

  Widget _bottomBar(AppLocalizations l) {
    final running = _rest.restLeft > 0;
    final shown = running
        ? _rest.restLeft
        : (_rest.restTotal == 0 ? widget.restSeconds : _rest.restTotal);
    final clock = _clockOf(shown);
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
      decoration: const BoxDecoration(
        color: AppColors.background,
        border: Border(top: BorderSide(color: AppColors.hairline)),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.hairline),
            ),
            child: Column(
              children: [
                // The timer itself is the button: tap it to start the rest, and
                // tap it again to stop. A rest that only starts when a set is
                // ticked is a rest he cannot use on his own terms.
                Row(
                  children: [
                    Flexible(
                      // A narrow phone shrinks this group instead of pushing
                      // the clock off the bar.
                      child: GestureDetector(
                        onTap: running
                            ? _rest.skip
                            : () => _rest.begin(_rest.restTotal == 0
                                ? widget.restSeconds
                                : _rest.restTotal),
                        behavior: HitTestBehavior.opaque,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: AlignmentDirectional.centerStart,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(running ? Icons.timer : Icons.timer_outlined,
                                  size: 18, color: AppColors.red),
                              const SizedBox(width: 10),
                              Text(l.restLabel,
                                  style: AppTypography.title
                                      .copyWith(fontSize: 14)),
                              const SizedBox(width: 6),
                              Text(clock,
                                  key: const ValueKey('rest-clock'),
                                  style: AppTypography.title
                                      .copyWith(fontSize: 14)),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: _rest.skip,
                      child: Text(l.skipRest,
                          style: AppTypography.label
                              .copyWith(fontSize: 12, color: AppColors.red)),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    RestAdjustButton(
                        label: l.restMinus, onTap: () => _nudgeRest(-15)),
                    const SizedBox(width: 6),
                    RestAdjustButton(
                        label: l.restPlus, onTap: () => _nudgeRest(15)),
                    const SizedBox(width: 6),
                    PopupMenuButton<int>(
                      tooltip: l.restPick,
                      color: AppColors.surfaceCard,
                      onSelected: _setRestLength,
                      itemBuilder: (context) => [
                        for (final seconds in const [30, 45, 60, 90, 120, 180])
                          PopupMenuItem<int>(
                            value: seconds,
                            child: Text(_clockOf(seconds),
                                style:
                                    AppTypography.label.copyWith(fontSize: 13)),
                          ),
                      ],
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        // The chevron alone: a narrow phone has no room for a
                        // second label beside the two buttons, and the tooltip
                        // carries the name for anyone who needs it.
                        child: Icon(Icons.expand_more_rounded,
                            size: 18, color: AppColors.textDim),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 52,
            width: double.infinity,
            child: FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.red,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
              ),
              onPressed: _finish,
              child: Text(l.finishWorkout,
                  style: AppTypography.title
                      .copyWith(fontSize: 16, color: Colors.white)),
            ),
          ),
        ],
      ),
    );
  }
}
