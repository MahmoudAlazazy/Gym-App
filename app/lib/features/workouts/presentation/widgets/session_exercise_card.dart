import 'package:flutter/material.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/script_text.dart';
import 'exercise_title.dart';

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
  /// The rest this exercise takes. The coach's prescription on the server is
  /// his; the client may shorten or lengthen it for himself, and this holds the
  /// length he chose.
  int restSeconds;

  /// What the coach prescribed for the bar, shown beside every set so the client
  /// is not guessing. Each set starts with it in the field; what he types is his
  /// own number and that is what gets logged.
  final double? targetWeightKg;
  double? weightKg;
  LogStatus status;

  /// One entry per set the coach prescribed. A set counts as done when it has
  /// a weight and is ticked; that is what gets written to workout_logs.
  late final List<SetEntry> entries = [
    for (var i = 0; i < sets; i++)
      SetEntry(setNumber: i + 1, weightKg: targetWeightKg),
  ];

  int get doneSets => entries.where((e) => e.done).length;
}

class SetEntry {
  SetEntry({required this.setNumber, this.weightKg});

  final int setNumber;
  double? weightKg;
  bool done = false;
}

/// One exercise's card: the name, the coach's prescription with the progress
/// chip and Skip, then a row per set with its weight field and its tick.
///
/// It is one widget because two screens show it: the live session, where the
/// ticks are written as the client works, and the exercise page, where the same
/// prescription sits under the video. Neither screen owns a copy of the layout.
///
/// The card draws; the screen decides what a tick means. Every interaction goes
/// out through a callback so the write stays with the screen that knows the
/// assignment it belongs to.
class SessionExerciseCard extends StatelessWidget {
  const SessionExerciseCard({
    super.key,
    required this.exercise,
    required this.onSetTapped,
    required this.onSkipTapped,
    this.onWeightChanged,
  });

  final LoggedExercise exercise;
  final void Function(SetEntry entry) onSetTapped;
  final VoidCallback onSkipTapped;
  final void Function(SetEntry entry, double? weight)? onWeightChanged;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final e = exercise;
    final done = e.status == LogStatus.done;
    final skipped = e.status == LogStatus.skipped;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: done ? const Color(0x332ECC71) : AppColors.hairline,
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
              // A numbers-and-symbols run in an Arabic paragraph reorders: it
              // read "x 10 3" on his screen. The run is laid out left to right
              // as one block, and the Arabic unit stays outside it.
              Directionality(
                textDirection: TextDirection.ltr,
                child: Text(
                    e.targetWeightKg == null
                        ? '${e.sets} × ${e.reps}'
                        : '${e.sets} × ${e.reps} · '
                            '${e.targetWeightKg == e.targetWeightKg!.roundToDouble() ? e.targetWeightKg!.round() : e.targetWeightKg}',
                    style: AppTypography.subtitle.copyWith(fontSize: 11.5)),
              ),
              if (e.targetWeightKg != null) ...[
                const SizedBox(width: 4),
                Text(l.kgUnit,
                    style: AppTypography.subtitle.copyWith(fontSize: 11.5)),
              ],
              const SizedBox(width: 8),
              // How many of the prescribed sets are ticked: 2 / 4, green once the
              // exercise is complete. A skipped exercise shows none.
              if (!skipped)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                  decoration: BoxDecoration(
                    color: e.doneSets == e.sets
                        ? const Color(0x242ECC71)
                        : AppColors.surfaceInset,
                    borderRadius: BorderRadius.circular(7),
                    border: Border.all(
                        color: e.doneSets == e.sets
                            ? AppColors.greenBright
                            : AppColors.hairline),
                  ),
                  // The chip is two numbers and a slash: an RTL paragraph would
                  // reorder it to "4 / 0", so it is laid out left to right.
                  child: Directionality(
                    textDirection: TextDirection.ltr,
                    child: Text('${e.doneSets} / ${e.sets}',
                        style: AppTypography.label.copyWith(
                            fontSize: 10.5,
                            color: e.doneSets == e.sets
                                ? AppColors.greenBright
                                : AppColors.textSecondary)),
                  ),
                ),
              // Skip sits at the right edge, in line with the tick column below
              // it, so the row reads: what to do, how far along, and the way out.
              const Spacer(),
              GestureDetector(
                onTap: onSkipTapped,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: skipped
                        ? const Color(0x1F9C9C9E)
                        : AppColors.surfaceInset,
                    borderRadius: BorderRadius.circular(7),
                    border: Border.all(
                        color: skipped
                            ? AppColors.textSecondary
                            : AppColors.hairline),
                  ),
                  child: Text(l.skip,
                      style: AppTypography.label.copyWith(
                          fontSize: 10.5,
                          color: skipped
                              ? AppColors.textSecondary
                              : AppColors.textDim)),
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
                  // One line, never two: «مجموعة 1» broke into "مجموعة" over
                  // "1" at this width. It is a number and a word, so it stays
                  // whole and the row gives it the space it needs.
                  SizedBox(
                    width: 58,
                    child: Text(
                      l.setNumber(entry.setNumber),
                      maxLines: 1,
                      softWrap: false,
                      overflow: TextOverflow.visible,
                      style: AppTypography.subtitle.copyWith(fontSize: 11.5),
                    ),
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
                          // The unit is part of the field's own label now: a
                          // separate «كجم» beside a hint that already said
                          // «الوزن (كجم)» printed it twice.
                          Expanded(
                            child: TextFormField(
                              initialValue:
                                  entry.weightKg?.toStringAsFixed(1) ?? '',
                              onChanged: (v) => onWeightChanged?.call(
                                  entry, double.tryParse(v)),
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                      decimal: true),
                              style: AppTypography.label.copyWith(fontSize: 13),
                              decoration: InputDecoration(
                                isDense: true,
                                border: InputBorder.none,
                                hintText: l.weightHint,
                                hintStyle: AppTypography.subtitle
                                    .copyWith(fontSize: 11.5),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    // Named so a test can tick a set the way he does.
                    key: ValueKey('set-tick-${entry.setNumber}'),
                    onTap: () => onSetTapped(entry),
                    child: Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: entry.done
                            ? const Color(0x242ECC71)
                            : AppColors.surfaceInset,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                            color: entry.done
                                ? AppColors.greenBright
                                : AppColors.hairline),
                      ),
                      child: Icon(Icons.check,
                          size: 16,
                          color: entry.done
                              ? AppColors.greenBright
                              : AppColors.textDim),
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
