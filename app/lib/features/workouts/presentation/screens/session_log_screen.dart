import 'dart:async';

import 'package:flutter/material.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';
import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/demo_badge.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../domain/usecases/workout_usecases.dart';
import '../widgets/exercise_title.dart';

enum LogStatus { pending, done, skipped }

/// One assigned exercise with what the client actually did.
class LoggedExercise {
  LoggedExercise({
    required this.name,
    this.workoutExerciseId,
    required this.sets,
    required this.reps,
    this.weightKg,
    this.status = LogStatus.pending,
    this.restSeconds = 60,
    this.targetWeightKg,
  });

  final String name;

  /// Row id in `workout_exercises`; needed to write status back.
  final String? workoutExerciseId;
  final int sets;
  final String reps;

  /// The rest the coach set between sets, counted down after each tick.
  final int restSeconds;

  /// What the coach prescribed for the bar, shown beside every set so the client
  /// is not guessing. Each set starts with it in the field; what he types is his
  /// own number and that is what gets logged.
  final double? targetWeightKg;
  double? weightKg;
  LogStatus status;

  /// One entry per set the coach prescribed. A set counts as done when it has
  /// a weight and is ticked; that is what gets written to workout_logs.
  late final List<SetEntry> entries = [
    for (var i = 0; i < sets; i++) SetEntry(setNumber: i + 1, weightKg: targetWeightKg),
  ];

  int get doneSets => entries.where((e) => e.done).length;
}

class SetEntry {
  SetEntry({required this.setNumber, this.weightKg});

  final int setNumber;
  double? weightKg;
  bool done = false;
}

/// Client side of an assigned workout: read-only on the plan itself (the coach
/// authored it), editable only on what he did: weight per exercise, done or
/// skipped. He cannot add, remove or reorder exercises here.
class SessionLogScreen extends StatefulWidget {
  const SessionLogScreen({
    super.key,
    this.workoutTitle,
    this.coachName,
    this.exercises = const [],
    this.onFinish,
    this.logSet,
    this.setExerciseStatus,
    this.assignmentId,
  });

  /// Null means the demo title, in the app's language.
  final String? workoutTitle;
  /// Null when the session does not know the coach's name: the line is then
  /// left out rather than naming a coach who is not his.
  final String? coachName;
  final List<LoggedExercise> exercises;
  final VoidCallback? onFinish;

  /// When set, marking an exercise done or skipped is written to Supabase.
  final LogSet? logSet;
  final SetExerciseStatus? setExerciseStatus;
  final String? assignmentId;

  @override
  State<SessionLogScreen> createState() => _SessionLogScreenState();
}

class _SessionLogScreenState extends State<SessionLogScreen> {
  late final List<LoggedExercise> _items = [...widget.exercises];

  /// The rest that is running, if any: which exercise it belongs to and how
  /// many seconds are left. Ticking a set starts it from that exercise's own
  /// rest, so the client rests as long as his coach prescribed.
  Timer? _rest;
  int _restLeft = 0;
  String? _restFor;

  void _startRest(LoggedExercise e) {
    _rest?.cancel();
    if (e.restSeconds <= 0) return;
    setState(() {
      _restFor = e.name;
      _restLeft = e.restSeconds;
    });
    _rest = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() {
        _restLeft -= 1;
        if (_restLeft <= 0) {
          timer.cancel();
          _restFor = null;
        }
      });
    });
  }

  void _stopRest() {
    _rest?.cancel();
    setState(() {
      _restFor = null;
      _restLeft = 0;
    });
  }

  @override
  void dispose() {
    _rest?.cancel();
    super.dispose();
  }

  int get _doneSets => _items.fold(0, (sum, e) => sum + e.doneSets);
  int get _totalSets => _items.fold(0, (sum, e) => sum + e.entries.length);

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
                    child: const Icon(Icons.arrow_back, size: 22, color: Colors.white),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Two lines: an Arabic session name is not cut to make
                        // room for the set counter.
                        Text(widget.workoutTitle ?? AppLocalizations.of(context).demoPushDay,
                            maxLines: 2,
                            style: AppTypography.title.copyWith(fontSize: 18, height: 1.2)),
                        const SizedBox(height: 2),
                        if (widget.coachName != null)
                          Text(AppLocalizations.of(context).setByCoach(widget.coachName!),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.subtitle.copyWith(fontSize: 11.5)),
                        if (widget.logSet == null) ...[
                          const SizedBox(height: 4),
                          const DemoBadge(),
                        ],
                      ],
                    ),
                  ),
                  Text(AppLocalizations.of(context).setsCount(_doneSets, _totalSets),
                      style: AppTypography.label.copyWith(fontSize: 13, color: AppColors.red)),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: _items.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(28),
                        child: Text(
                          AppLocalizations.of(context).sessionLogEmpty,
                          textAlign: TextAlign.center,
                          style: AppTypography.subtitle.copyWith(fontSize: 13, height: 1.5),
                        ),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                      itemCount: _items.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (context, i) => _card(i),
                    ),
            ),
            if (_restFor != null)
              Container(
                margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.hairline),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.timer_outlined, size: 18, color: AppColors.red),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        '${AppLocalizations.of(context).restLabel}  '
                        '${_restLeft ~/ 60}:${(_restLeft % 60).toString().padLeft(2, '0')}',
                        style: AppTypography.title.copyWith(fontSize: 15, letterSpacing: 0),
                      ),
                    ),
                    GestureDetector(
                      onTap: _stopRest,
                      behavior: HitTestBehavior.opaque,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                        child: Text(AppLocalizations.of(context).skipRest,
                            style: AppTypography.label.copyWith(
                                fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.red)),
                      ),
                    ),
                  ],
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: SizedBox(
                height: 46,
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    if (widget.logSet == null) {
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                        content: Text(AppLocalizations.of(context).demoSessionNotSaved),
                        backgroundColor: AppColors.surfaceCard,
                      ));
                      return;
                    }
                    widget.onFinish?.call();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.red,
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: Text(AppLocalizations.of(context).finishWorkout,
                      style: AppTypography.label.copyWith(fontSize: 14.5, fontWeight: FontWeight.w700)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _writeSet(LoggedExercise e, SetEntry entry) async {
    final useCase = widget.logSet;
    final assignmentId = widget.assignmentId;
    final exerciseId = e.workoutExerciseId;
    if (useCase == null || assignmentId == null || exerciseId == null) return;
    final result = await useCase(
      assignmentId: assignmentId,
      workoutExerciseId: exerciseId,
      setNumber: entry.setNumber,
      reps: int.tryParse(e.reps),
      weightKg: entry.weightKg,
      skipped: !entry.done,
    );
    if (!mounted) return;
    result.fold((_) {}, (error) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(AppLocalizations.of(context).setSaveFailed),
        backgroundColor: AppColors.surfaceCard,
      ));
    });
  }

  Future<void> _writeStatus(LoggedExercise e) async {
    final useCase = widget.setExerciseStatus;
    final assignmentId = widget.assignmentId;
    final exerciseId = e.workoutExerciseId;
    if (useCase == null || assignmentId == null || exerciseId == null) return;
    final result = await useCase(
      assignmentId: assignmentId,
      workoutExerciseId: exerciseId,
      status: e.status.name,
    );
    if (!mounted) return;
    result.fold((_) {}, (error) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(AppLocalizations.of(context).saveThatFailed),
        backgroundColor: AppColors.surfaceCard,
      ));
    });
  }

  Widget _card(int i) {
    final e = _items[i];
    final done = e.status == LogStatus.done;
    final skipped = e.status == LogStatus.skipped;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: done
              ? const Color(0x332ECC71)
              : skipped
                  ? AppColors.hairline
                  : AppColors.hairline,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // The name gets the whole width and wraps instead of being cut to dots:
          // a session line has to say which exercise it is, and the numbers are
          // the second line's job.
          ScriptText(displayExerciseName(e.name),
              maxLines: 2,
              style: AppTypography.label.copyWith(
                  fontSize: 14,
                  color: skipped ? AppColors.textDim : Colors.white,
                  decoration: skipped ? TextDecoration.lineThrough : null)),
          const SizedBox(height: 4),
          Row(
            children: [
              // Sets, reps and the load the coach prescribed: the client reads
              // "4 x 10 · 40 kg" before he touches the field, which already holds
              // that 40 for each set.
              Text(
                  e.targetWeightKg == null
                      ? '${e.sets} x ${e.reps}'
                      : '${e.sets} x ${e.reps} · '
                          '${e.targetWeightKg == e.targetWeightKg!.roundToDouble() ? e.targetWeightKg!.round() : e.targetWeightKg} '
                          '${AppLocalizations.of(context).kgUnit}',
                  style: AppTypography.subtitle.copyWith(fontSize: 11.5)),
              const SizedBox(width: 8),
              // How many of the prescribed sets are ticked: 2 / 4, green once the
              // exercise is complete. A skipped exercise shows none.
              if (!skipped)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                  decoration: BoxDecoration(
                    color: e.doneSets == e.sets
                        ? const Color(0x242ECC71)
                        : AppColors.surfaceInset,
                    borderRadius: BorderRadius.circular(7),
                    border: Border.all(
                        color: e.doneSets == e.sets ? AppColors.greenBright : AppColors.hairline),
                  ),
                  child: Text('${e.doneSets} / ${e.sets}',
                      style: AppTypography.label.copyWith(
                          fontSize: 10.5,
                          color: e.doneSets == e.sets
                              ? AppColors.greenBright
                              : AppColors.textSecondary)),
                ),
              // Skip sits at the right edge, in line with the tick column below
              // it, so the row reads: what to do, how far along, and the way out.
              const Spacer(),
              GestureDetector(
                onTap: () {
                  setState(() {
                    e.status =
                        e.status == LogStatus.skipped ? LogStatus.pending : LogStatus.skipped;
                  });
                  _writeStatus(e);
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: skipped ? const Color(0x1F9C9C9E) : AppColors.surfaceInset,
                    borderRadius: BorderRadius.circular(7),
                    border: Border.all(
                        color: skipped ? AppColors.textSecondary : AppColors.hairline),
                  ),
                  child: Text(AppLocalizations.of(context).skip,
                      style: AppTypography.label.copyWith(
                          fontSize: 10.5,
                          color: skipped ? AppColors.textSecondary : AppColors.textDim)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          for (final entry in e.entries)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                children: [
                  SizedBox(
                    width: 44,
                    child: Text(AppLocalizations.of(context).setNumber(entry.setNumber),
                        style: AppTypography.subtitle.copyWith(fontSize: 11.5)),
                  ),
                  Expanded(
                    child: Container(
                      height: 34,
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceInset,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppColors.hairline),
                      ),
                      child: Row(
                        children: [
                          Text(AppLocalizations.of(context).kgUnit, style: AppTypography.subtitle.copyWith(fontSize: 10.5)),
                          const SizedBox(width: 6),
                          Expanded(
                            child: TextFormField(
                              initialValue: entry.weightKg?.toStringAsFixed(1) ?? '',
                              onChanged: (v) => entry.weightKg = double.tryParse(v),
                              keyboardType:
                                  const TextInputType.numberWithOptions(decimal: true),
                              style: AppTypography.label.copyWith(fontSize: 13),
                              decoration: InputDecoration(
                                isDense: true,
                                border: InputBorder.none,
                                hintText: AppLocalizations.of(context).weightHint,
                                hintStyle: AppTypography.subtitle.copyWith(fontSize: 11.5),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: () {
                      setState(() {
                        entry.done = !entry.done;
                        // The exercise counts as done only when every set the
                        // coach prescribed is ticked: one set in is not a
                        // finished exercise, and the client should see how far
                        // he still has to go.
                        if (e.doneSets == e.sets) {
                          e.status = LogStatus.done;
                        } else if (e.status == LogStatus.done) {
                          e.status = LogStatus.pending;
                        }
                      });
                      _writeSet(e, entry);
                      if (entry.done) {
                        _writeStatus(e);
                        // The rest starts the moment a set is ticked, for as
                        // long as the coach set it on that exercise.
                        _startRest(e);
                      }
                    },
                    child: Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: entry.done
                            ? const Color(0x242ECC71)
                            : AppColors.surfaceInset,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                            color: entry.done ? AppColors.greenBright : AppColors.hairline),
                      ),
                      child: Icon(Icons.check,
                          size: 16,
                          color: entry.done ? AppColors.greenBright : AppColors.textDim),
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
