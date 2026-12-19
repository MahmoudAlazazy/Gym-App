import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';
import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../data/datasources/api_session_source.dart';
import '../widgets/exercise_clip_player.dart';
import '../widgets/exercise_title.dart';
import '../widgets/muscle_map_body.dart';
import '../widgets/muscle_slug_mapper.dart';
import '../../data/rest_alarm.dart';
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

  /// The `workout_exercises` row the set logs are written against.
  final String? workoutExerciseId;

  /// Where the ticks and the set logs go. Null in a golden or a build with no
  /// network, where the page shows its state and claims nothing was logged.
  final ApiSessionSource? sessionSource;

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
  Timer? _rest;

  /// When this rest ends, on the wall clock. The countdown is read from this,
  /// never from the number of ticks that have fired: a locked screen, a trip to
  /// another app or a dropped frame all leave the number correct.
  DateTime? _restEndsAt;
  int _restLeft = 0;

  /// The length this rest was started with, which is what the buttons adjust.
  int _restTotal = 0;
  bool _started = false;

  /// A rest length he chose for this exercise, kept on the device so the next
  /// set rests for it too. The coach's prescription on the server is his own and
  /// is not rewritten from here.
  static const String _restKeyPrefix = 'rest_seconds:';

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
    _rest?.cancel();
    unawaited(widget.restAlarm?.cancel() ?? Future<void>.value());
    super.dispose();
  }

  bool get _hasMedia => widget.mediaUrl != null && widget.mediaUrl!.isNotEmpty;
  bool get _hasClip =>
      widget.mediaClipUrl != null && widget.mediaClipUrl!.isNotEmpty;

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
    try {
      await source.logSet(
        assignmentId: assignment,
        exerciseId: exercise.workoutExerciseId ?? '',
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
    _beginRest(exercise.restSeconds);
  }

  DateTime _now() => (widget.clock ?? DateTime.now)();

  void _beginRest(int seconds) {
    if (seconds <= 0) return;
    _rest?.cancel();
    _restTotal = seconds;
    _restEndsAt = _now().add(Duration(seconds: seconds));
    final alarm = widget.restAlarm;
    if (alarm != null && _restEndsAt != null) {
      unawaited(alarm.schedule(_restEndsAt!,
          title: 'خلص وقت الراحة', body: 'كمّل التمرينة.'));
    }
    setState(() => _restLeft = seconds);
    _rest =
        Timer.periodic(const Duration(milliseconds: 500), (_) => _tickRest());
  }

  void _tickRest() {
    if (!mounted) {
      _rest?.cancel();
      return;
    }
    final endsAt = _restEndsAt;
    if (endsAt == null) return;
    final left = endsAt.difference(_now()).inMilliseconds;
    if (left <= 0) {
      _rest?.cancel();
      setState(() {
        _restLeft = 0;
        _restEndsAt = null;
      });
      _ring();
      return;
    }
    final seconds = (left / 1000).ceil();
    if (seconds != _restLeft) setState(() => _restLeft = seconds);
  }

  void _skipRest() {
    _rest?.cancel();
    unawaited(widget.restAlarm?.cancel() ?? Future<void>.value());
    setState(() {
      _restLeft = 0;
      _restEndsAt = null;
    });
  }

  /// The bell at the end of a rest: a sound, a buzz, and a line in the log so
  /// the fact that it rang is a record rather than a guess.
  void _ring() {
    debugPrint('[rest] finished after ${_restTotal}s');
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
    final length = seconds.clamp(15, 600);
    final exercise = _exercise;
    if (exercise != null) {
      setState(() => exercise.restSeconds = length);
      final id = exercise.workoutExerciseId;
      if (id != null && id.isNotEmpty) {
        unawaited(SharedPreferences.getInstance()
            .then((prefs) => prefs.setInt('$_restKeyPrefix$id', length)));
      }
    }
    if (_restEndsAt != null) {
      _beginRest(length);
    } else {
      setState(() {
        _restTotal = length;
        _restLeft = 0;
      });
    }
  }

  void _nudgeRest(int delta) {
    final base = _restEndsAt != null
        ? _restLeft
        : (_restTotal == 0 ? widget.restSeconds : _restTotal);
    _setRestLength(base + delta);
  }

  Future<void> _loadSavedRest() async {
    final id = _exercise?.workoutExerciseId;
    if (id == null || id.isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getInt('$_restKeyPrefix$id');
    if (saved == null || !mounted) return;
    setState(() {
      _exercise?.restSeconds = saved;
      _restTotal = saved;
    });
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
    final l = AppLocalizations.of(context);
    final exercise = _exercise;
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                children: [
                  _mediaArea(context),
                  const SizedBox(height: 16),
                  if (exercise != null)
                    // The session card, the same widget the live session draws.
                    SessionExerciseCard(
                      exercise: exercise,
                      onSetTapped: (entry) {
                        setState(() {
                          entry.done = !entry.done;
                          if (exercise.doneSets == exercise.sets) {
                            exercise.status = LogStatus.done;
                          } else if (exercise.status == LogStatus.done) {
                            exercise.status = LogStatus.pending;
                          }
                        });
                        _writeSet(exercise, entry);
                        if (entry.done) {
                          _writeStatus(exercise);
                          _startRest(exercise);
                        }
                      },
                      onSkipTapped: () {
                        setState(() {
                          exercise.status = exercise.status == LogStatus.skipped
                              ? LogStatus.pending
                              : LogStatus.skipped;
                        });
                        _writeStatus(exercise);
                      },
                      onWeightChanged: (entry, weight) =>
                          entry.weightKg = weight,
                    )
                  else ...[
                    Row(
                      children: [
                        Expanded(
                          child: Text(_name,
                              style: AppTypography.title
                                  .copyWith(fontSize: 19, letterSpacing: -0.3)),
                        ),
                        const Icon(Icons.more_horiz,
                            size: 22, color: AppColors.textSecondary),
                      ],
                    ),
                    if (widget.setsReps != null) ...[
                      const SizedBox(height: 4),
                      Text(widget.setsReps!,
                          style: AppTypography.subtitle.copyWith(fontSize: 13)),
                    ],
                  ],
                  // In a session the card above already names the movement and
                  // what the coach set, which is the shape the client approved;
                  // the body-part and equipment tags belong to the catalogue.
                  if (!_inSession) ...[
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        if (widget.bodyPart != null) _tag(widget.bodyPart!),
                        if (widget.equipment != null) _tag(widget.equipment!),
                      ],
                    ),
                  ],
                  if (_hasMuscles) ...[
                    const SizedBox(height: 22),
                    Text(l.musclesWorked,
                        style:
                            AppTypography.sectionTitle.copyWith(fontSize: 14)),
                    const SizedBox(height: 10),
                    _muscleViews(context),
                  ],
                  if (widget.instructions.isNotEmpty) ...[
                    const SizedBox(height: 22),
                    Text(l.howToDoIt,
                        style:
                            AppTypography.sectionTitle.copyWith(fontSize: 14)),
                    const SizedBox(height: 10),
                    for (var i = 0; i < widget.instructions.length; i++)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('${i + 1}',
                                style: AppTypography.label.copyWith(
                                    fontSize: 13, color: AppColors.red)),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(widget.instructions[i],
                                  style: AppTypography.subtitle
                                      .copyWith(fontSize: 13.5, height: 1.5)),
                            ),
                          ],
                        ),
                      ),
                  ],
                ],
              ),
            ),
            if (_inSession) _bottomBar(l),
            if (!_inSession && widget.onAddToSession != null) _addBar(l),
          ],
        ),
      ),
    );
  }

  /// Adds this movement to a session he is building. Only drawn where there is
  /// somewhere to add it: a session screen is already one.
  Widget _addBar(AppLocalizations l) => Container(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
        decoration: const BoxDecoration(
          color: AppColors.background,
          border: Border(top: BorderSide(color: AppColors.hairline)),
        ),
        child: SizedBox(
          height: 48,
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: widget.onAddToSession,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.red,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
            ),
            icon: const Icon(Icons.add_rounded, size: 20),
            label: Text(l.addToSession,
                style: AppTypography.label.copyWith(fontSize: 14)),
          ),
        ),
      );

  /// The two buttons that move the rest by a quarter of a minute.
  Widget _adjustButton(String label, VoidCallback onTap) => GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
          decoration: BoxDecoration(
            color: AppColors.surfaceRaised,
            borderRadius: BorderRadius.circular(7),
          ),
          child: Directionality(
            textDirection: TextDirection.ltr,
            child:
                Text(label, style: AppTypography.label.copyWith(fontSize: 11)),
          ),
        ),
      );

  static String _clockOf(int seconds) =>
      '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';

  Widget _bottomBar(AppLocalizations l) {
    final running = _restLeft > 0;
    final shown = running
        ? _restLeft
        : (_restTotal == 0 ? widget.restSeconds : _restTotal);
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
                            ? _skipRest
                            : () => _beginRest(_restTotal == 0
                                ? widget.restSeconds
                                : _restTotal),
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
                      onTap: _skipRest,
                      child: Text(l.skipRest,
                          style: AppTypography.label
                              .copyWith(fontSize: 12, color: AppColors.red)),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    _adjustButton(l.restMinus, () => _nudgeRest(-15)),
                    const SizedBox(width: 6),
                    _adjustButton(l.restPlus, () => _nudgeRest(15)),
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

  Widget _mediaArea(BuildContext context) {
    return AspectRatio(
      aspectRatio: 4 / 3,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (_hasClip)
              ExerciseClipPlayer(
                url: widget.mediaClipUrl!,
                posterUrl: _hasMedia ? widget.mediaUrl : null,
              )
            else if (_hasMedia)
              Image.network(widget.mediaUrl!, fit: BoxFit.cover)
            else
              ColoredBox(
                color: AppColors.surface,
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.videocam_off_outlined,
                          size: 34, color: AppColors.textDim),
                      const SizedBox(height: 10),
                      Text(AppLocalizations.of(context).noDemoYet,
                          style: AppTypography.subtitle.copyWith(fontSize: 13)),
                    ],
                  ),
                ),
              ),
            if (_hasMedia && !_hasClip)
              const Center(
                child: Icon(Icons.play_circle_fill,
                    size: 58, color: Color(0xE6FFFFFF)),
              ),
            Positioned(
              left: 12,
              bottom: 12,
              child: _pill(
                icon: Icons.close_fullscreen,
                label: AppLocalizations.of(context).minimize,
                onTap: () => Navigator.of(context).maybePop(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Set<String> get _primarySlugs =>
      muscleSlugs([if (widget.targetMuscle != null) widget.targetMuscle!]);
  Set<String> get _secondarySlugs => muscleSlugs(widget.secondaryMuscles);

  bool get _hasMuscles =>
      _primarySlugs.isNotEmpty || _secondarySlugs.isNotEmpty;

  /// Front, and the back too when the exercise works anything on it.
  Widget _muscleViews(BuildContext context) {
    final all = {..._primarySlugs, ..._secondarySlugs};
    final needsBack = all.any(isBackMuscle);
    final views = <Widget>[
      _muscleView('front', AppLocalizations.of(context).front),
      if (needsBack) _muscleView('back', AppLocalizations.of(context).back),
    ];
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < views.length; i++) ...[
          if (i > 0) const SizedBox(width: 10),
          Expanded(child: views[i]),
        ],
      ],
    );
  }

  Widget _muscleView(String side, String label) {
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 6),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.hairline),
      ),
      child: Column(
        children: [
          SizedBox(
            height: 190,
            child: MuscleMapBody(
              side: side,
              primary: _primarySlugs,
              secondary: _secondarySlugs,
              height: 190,
            ),
          ),
          const SizedBox(height: 4),
          ScriptText(label,
              style: AppTypography.caption.copyWith(color: AppColors.textDim)),
        ],
      ),
    );
  }

  Widget _pill(
      {required IconData icon,
      required String label,
      required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: const Color(0xCC000000),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.hairlineStrong),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: Colors.white),
            const SizedBox(width: 6),
            ScriptText(label,
                style: AppTypography.label.copyWith(fontSize: 12)),
          ],
        ),
      ),
    );
  }

  Widget _tag(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.hairline),
      ),
      child: Text(text, style: AppTypography.subtitle.copyWith(fontSize: 12)),
    );
  }
}
