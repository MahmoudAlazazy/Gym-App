import 'package:flutter/material.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';
import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/app_chip.dart';
import '../../../../core/ui/widgets/load_states.dart';
import '../../../../core/ui/widgets/screen_header.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../../home/domain/entities/home_overview.dart';
import '../../../home/presentation/home_controller.dart';
import '../../../catalogue/presentation/exercise_terms.dart';

/// Reference: "PUSH DAY" session detail - centred title, coach line, muscle
/// chips, the hero photo, the exercise rows, and the Start workout action
/// pinned to the bottom.
///
/// The session is the one the server holds for today: its title, the coach it
/// belongs to, the muscles its exercises train, and each exercise with its own
/// sets and reps. With no [controller] the screen is the demo build and says so
/// rather than inventing a session.
class PushDayScreen extends StatelessWidget {
  const PushDayScreen({super.key, this.controller, this.onStart});

  final HomeController? controller;

  /// Opens the session that is on screen. Null when there is nothing to open.
  final void Function(String assignmentId)? onStart;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    if (c == null) return _body(context, null);
    return AnimatedBuilder(animation: c, builder: (_, __) => _body(context, c));
  }

  Widget _body(BuildContext context, HomeController? c) {
    final l = AppLocalizations.of(context);
    final today = c?.overview?.today;
    final coach = c?.overview?.coach?.name;
    final busy = c?.busy ?? false;
    final failed = c?.failure != null;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 44, 16, 24),
                child: Column(
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        BackChevron(onTap: () => Navigator.of(context).maybePop()),
                        const SizedBox(width: 8),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(today?.title ?? l.pushDayTitle,
                                style: AppTypography.screenTitle.copyWith(fontSize: 30, height: 0.95)),
                            const SizedBox(height: 5),
                            Text(l.coachLine(coach ?? l.homeNoCoachYet),
                                style: AppTypography.subtitle.copyWith(fontSize: 12.5)),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    if (today != null && today.focus.isNotEmpty)
                      // The chips scroll sideways rather than squeezing: a
                      // session can train four muscles and a label never gets
                      // cut to fit.
                      // Wrapped, not scrolled: a chip is never cut at the edge
                      // of the screen in either language.
                      Wrap(
                        spacing: 10,
                        runSpacing: 8,
                        children: [
                          for (final code in today.focus)
                            // Muscle tags, not buttons: they name the session,
                            // they do not filter anything.
                            AppChip(
                                label: muscleName(l, code,
                                    arabic:
                                        Localizations.localeOf(context).languageCode == 'ar'),
                                accent: true),
                        ],
                      ),
                    if (today != null && today.focus.isNotEmpty) const SizedBox(height: 16),
                    // The stock hero was a bench press whatever the session
                    // was. The session card carries only what the session says:
                    // its exercise count and the muscles it trains.
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: AppColors.hairline),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: const Color(0x29FF3B3B),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(Icons.fitness_center_rounded,
                                size: 21, color: AppColors.red),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(today == null
                                        ? l.pushDayTitle
                                        : l.homeExercisesOnly(today.exercises.length),
                                    style: AppTypography.title.copyWith(fontSize: 15)),
                                if (today?.durationMinutes != null) ...[
                                  const SizedBox(height: 2),
                                  Text(l.homeMinutesOnly(today!.durationMinutes!),
                                      style: AppTypography.subtitle.copyWith(fontSize: 12)),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    if (busy)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 32),
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    else if (failed)
                      LoadErrorState(
                        title: l.loadErrorTitle,
                        message: l.loadErrorBody,
                        retryLabel: l.retry,
                        onRetry: c?.load,
                      )
                    else if (today == null)
                      EmptyState(
                        icon: Icons.event_available_rounded,
                        title: l.pushDayNoSession,
                        body: l.pushDayNoSessionBody,
                      )
                    else if (today.exercises.isEmpty)
                      EmptyState(
                        icon: Icons.fitness_center_rounded,
                        title: l.pushDayNoExercises,
                        body: l.pushDayNoExercisesBody,
                      )
                    else
                      Container(
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: AppColors.hairline),
                        ),
                        child: Column(
                          children: [
                            for (var i = 0; i < today.exercises.length; i++) ...[
                              _row(
                                context: context,
                                exercise: today.exercises[i],
                                index: i,
                              ),
                              if (i != today.exercises.length - 1)
                                const Divider(color: AppColors.hairline, height: 1),
                            ],
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
            if (today != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                child: SizedBox(
                  height: 46,
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: onStart == null ? null : () => onStart!(today.assignmentId),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.red,
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    child: Text(l.startWorkout,
                        style: AppTypography.label
                            .copyWith(fontSize: 16, fontWeight: FontWeight.w700)),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// "4 جولات × 8-12 تكرار" when the coach wrote a range, and the plain number
  /// when he wrote one. The number is never guessed from a range.
  String _setsLine(AppLocalizations l, WorkoutExercise exercise) {
    final n = int.tryParse(exercise.reps.trim());
    return n == null
        // The range is two numbers with a dash: in an Arabic line the bidi
        // algorithm swaps them unless they are isolated, so 6-8 stays 6-8.
        ? l.setsByRepsText(
            exercise.sets,
            '\u200E${exercise.reps.trim().isEmpty ? '-' : exercise.reps.trim()}\u200E',
          )
        : l.setsByReps(exercise.sets, n);
  }

  /// The catalogue's Arabic name on an Arabic screen, the coach's own words
  /// when there is no linked exercise, and never a machine translation of his.
  String displayName(BuildContext context, WorkoutExercise exercise) {
    final ar = exercise.nameAr;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final name = isArabic && ar != null && ar.trim().isNotEmpty ? ar : exercise.name;
    return name;
  }

  /// The name as the row draws it: the whole thing, and when it is still too
  /// long for two lines the parenthetical goes rather than the words being cut.
  String rowTitle(BuildContext context, WorkoutExercise exercise) {
    final name = displayName(context, exercise).trim();
    if (name.length <= 24) return name;
    final withoutParens = name.replaceAll(RegExp(r'\s*[\(\[][^\)\]]*[\)\]]'), '').trim();
    return withoutParens.isEmpty ? name : withoutParens;
  }

  Widget _row({
    required BuildContext context,
    required WorkoutExercise exercise,
    required int index,
  }) {
    final l = AppLocalizations.of(context);
    // The session carries no picture per exercise, so the row shows the
    // exercise's own first letter rather than a photo of some other movement.
    final initial = exercise.name.trim().isEmpty ? '?' : exercise.name.trim()[0];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(11),
              child: Container(
                width: 48,
                height: 48,
                alignment: Alignment.center,
                color: AppColors.surfaceRaised,
                child: Text(initial,
                    style: AppTypography.title.copyWith(fontSize: 18, color: AppColors.textSecondary)),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Never an ellipsis: an exercise name wraps to as many lines
                  // as it needs and the row grows.
                  ScriptText(rowTitle(context, exercise),
                      style: AppTypography.title.copyWith(fontSize: 14, letterSpacing: -0.2),
                      maxLines: 2),
                  const SizedBox(height: 2),
                  Text(_setsLine(l, exercise),
                      style: AppTypography.subtitle.copyWith(fontSize: 12)),
                ],
              ),
            ),
            const SizedBox(width: 8),
          ],
        ),
    );
  }
}
