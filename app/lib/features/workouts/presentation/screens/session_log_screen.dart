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
  });

  final String name;

  /// Row id in `workout_exercises`; needed to write status back.
  final String? workoutExerciseId;
  final int sets;
  final String reps;
  double? weightKg;
  LogStatus status;

  /// One entry per set the coach prescribed. A set counts as done when it has
  /// a weight and is ticked; that is what gets written to workout_logs.
  late final List<SetEntry> entries = [
    for (var i = 0; i < sets; i++) SetEntry(setNumber: i + 1),
  ];

  int get doneSets => entries.where((e) => e.done).length;
}

class SetEntry {
  SetEntry({required this.setNumber});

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
    this.coachName = 'أحمد خالد',
    this.exercises = const [],
    this.onFinish,
    this.logSet,
    this.setExerciseStatus,
    this.assignmentId,
  });

  /// Null means the demo title, in the app's language.
  final String? workoutTitle;
  final String coachName;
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
                        Text(widget.workoutTitle ?? AppLocalizations.of(context).demoPushDay,
                            style: AppTypography.title.copyWith(fontSize: 18)),
                        const SizedBox(height: 2),
                        Text(AppLocalizations.of(context).setByCoach(widget.coachName),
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
        content: Text('${AppLocalizations.of(context).setSaveFailed} ${entry.setNumber}: ${error.message}'),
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
        content: Text('${AppLocalizations.of(context).saveThatFailed} ${error.message}'),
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
          Row(
            children: [
              Expanded(
                child: ScriptText(displayExerciseName(e.name),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.label.copyWith(
                        fontSize: 14,
                        color: skipped ? AppColors.textDim : Colors.white,
                        decoration: skipped ? TextDecoration.lineThrough : null)),
              ),
              const SizedBox(width: 8),
              Text('${e.sets} x ${e.reps}',
                  style: AppTypography.subtitle.copyWith(fontSize: 11.5)),
              const SizedBox(width: 8),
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
                        if (entry.done && e.status != LogStatus.done) {
                          e.status = LogStatus.done;
                        }
                        if (!entry.done && e.doneSets == 0) {
                          e.status = LogStatus.pending;
                        }
                      });
                      _writeSet(e, entry);
                      if (entry.done) _writeStatus(e);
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
