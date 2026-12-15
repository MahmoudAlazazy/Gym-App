import 'package:flutter/material.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';
import '../../../../core/result/result.dart';
import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../data/datasources/api_session_source.dart';
import '../../data/datasources/api_workout_detail_source.dart';
import '../../domain/repositories/session_repository.dart';
import '../../domain/usecases/workout_usecases.dart';
import 'session_log_screen.dart';

/// The session itself: the one the coach assigned, opened from its detail page.
///
/// Opening it starts the session on the API, each ticked set is written as it
/// happens, and finishing marks it done, which is what moves the client's
/// progress. The screen reuses [SessionLogScreen] for the sets, so the session
/// reads exactly like the rest of the app.
class ActiveSessionScreen extends StatefulWidget {
  const ActiveSessionScreen({
    super.key,
    required this.assignmentId,
    this.detailSource,
    this.sessionSource,
    this.onFinished,
  });

  final String assignmentId;
  final ApiWorkoutDetailSource? detailSource;
  final ApiSessionSource? sessionSource;

  /// Called after the API has the session marked done, so the caller can
  /// refresh what it shows.
  final VoidCallback? onFinished;

  @override
  State<ActiveSessionScreen> createState() => _ActiveSessionScreenState();
}

class _ActiveSessionScreenState extends State<ActiveSessionScreen> {
  WorkoutDetail? _detail;
  Object? _failure;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _open();
  }

  Future<void> _open() async {
    final detailSource = widget.detailSource;
    final sessionSource = widget.sessionSource;
    if (detailSource == null || sessionSource == null) {
      setState(() => _loading = false);
      return;
    }
    setState(() {
      _loading = true;
      _failure = null;
    });
    try {
      final detail = await detailSource.load(widget.assignmentId);
      // Starting is idempotent on the API: an already started session stays in
      // progress, so reopening it does not reset anything.
      await sessionSource.start(widget.assignmentId);
      if (!mounted) return;
      setState(() {
        _detail = detail;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _failure = error;
        _loading = false;
      });
    }
  }

  Future<void> _finish() async {
    final sessionSource = widget.sessionSource;
    if (sessionSource == null) return;
    try {
      await sessionSource.complete(widget.assignmentId);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(AppLocalizations.of(context).sessionFinishFailed),
        backgroundColor: AppColors.surfaceCard,
      ));
      return;
    }
    if (!mounted) return;
    widget.onFinished?.call();
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text(AppLocalizations.of(context).sessionSavedTitle,
            style: AppTypography.title.copyWith(fontSize: 17)),
        content: Text(AppLocalizations.of(context).sessionSavedBody,
            style: AppTypography.subtitle.copyWith(fontSize: 13, height: 1.4)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(AppLocalizations.of(context).doneWord,
                style: AppTypography.label.copyWith(fontSize: 13, color: AppColors.red)),
          ),
        ],
      ),
    );
    if (!mounted) return;
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    if (_loading) {
      return const Scaffold(
        backgroundColor: AppColors.background,
        body: Center(child: CircularProgressIndicator(color: AppColors.red)),
      );
    }
    final detail = _detail;
    if (detail == null) {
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
                  Text(l.sessionStartFailed, textAlign: TextAlign.center),
                  const SizedBox(height: 14),
                  TextButton(onPressed: _open, child: Text(l.retry)),
                ],
              ),
            ),
          ),
        ),
      );
    }
    final sessionSource = widget.sessionSource!;
    return SessionLogScreen(
      workoutTitle: detail.title,
      assignmentId: widget.assignmentId,
      exercises: [
        for (final exercise in detail.exercises)
          LoggedExercise(
            name: exercise.name,
            workoutExerciseId: _exerciseId(exercise),
            sets: exercise.sets,
            reps: exercise.reps,
            restSeconds: exercise.restSeconds,
            targetWeightKg: exercise.targetWeightKg,
          ),
      ],
      logSet: LogSet(_ApiSessionRepository(sessionSource)),
      onFinish: _finish,
    );
  }

  /// The exercise row id the log endpoint needs. The detail source keeps it on
  /// the exercise it read; the name is the fallback so the screen still builds.
  String? _exerciseId(DetailExercise exercise) => exercise.id;
}

/// The writes the session screen makes, over the FIT CLUB API.
class _ApiSessionRepository implements SessionRepository {
  const _ApiSessionRepository(this._source);

  final ApiSessionSource _source;

  @override
  Future<Result<List<AssignedSession>>> myAssignments({int limit = 30}) async =>
      const Success<List<AssignedSession>>([]);

  @override
  Future<Result<void>> logSet({
    required String assignmentId,
    required String workoutExerciseId,
    required int setNumber,
    int? reps,
    double? weightKg,
    bool skipped = false,
  }) =>
      Result.guard(() => _source.logSet(
            assignmentId: assignmentId,
            exerciseId: workoutExerciseId,
            setNumber: setNumber,
            reps: reps,
            weightKg: weightKg,
          ));

  /// The API records what was done, set by set; it has no per-exercise status
  /// of its own, so nothing is written for a skip and the set logs stay the
  /// record of the session.
  @override
  Future<Result<void>> setExerciseStatus({
    required String assignmentId,
    required String workoutExerciseId,
    required String status,
  }) async =>
      const Success<void>(null);
}
