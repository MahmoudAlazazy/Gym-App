import 'dart:async';

import 'package:flutter/material.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';
import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../data/datasources/api_session_source.dart';
import '../widgets/exercise_clip_player.dart';
import '../widgets/exercise_title.dart';
import '../widgets/muscle_map_body.dart';
import '../widgets/muscle_slug_mapper.dart';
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
    this.onFinished,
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
  int _restLeft = 0;
  bool _started = false;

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
    }
  }

  @override
  void dispose() {
    _rest?.cancel();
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
    _rest?.cancel();
    setState(() => _restLeft = exercise.restSeconds);
    _rest = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() => _restLeft--);
      if (_restLeft <= 0) timer.cancel();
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
          ],
        ),
      ),
    );
  }

  Widget _bottomBar(AppLocalizations l) {
    final running = _restLeft > 0;
    final minutes = (running ? _restLeft : widget.restSeconds) ~/ 60;
    final seconds = (running ? _restLeft : widget.restSeconds) % 60;
    final clock = '$minutes:${seconds.toString().padLeft(2, '0')}';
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
            child: Row(
              children: [
                const Icon(Icons.timer_outlined,
                    size: 18, color: AppColors.red),
                const SizedBox(width: 10),
                Text(l.restLabel,
                    style: AppTypography.title.copyWith(fontSize: 14)),
                const SizedBox(width: 6),
                Text(clock, style: AppTypography.title.copyWith(fontSize: 14)),
                const Spacer(),
                GestureDetector(
                  onTap: () {
                    _rest?.cancel();
                    setState(() => _restLeft = 0);
                  },
                  child: Text(l.skipRest,
                      style: AppTypography.label
                          .copyWith(fontSize: 12, color: AppColors.red)),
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
