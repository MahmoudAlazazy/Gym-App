import 'package:flutter/material.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';
import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/app_chip.dart';
import '../../../../core/ui/widgets/load_states.dart';
import '../../../../core/ui/widgets/screen_header.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../../catalogue/presentation/exercise_terms.dart';
import '../../../home/domain/entities/home_overview.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../home/presentation/home_cubit.dart';

/// "PUSH DAY" as his reference draws it: the plan pill at the top, the session's
/// title in the display face with the coach under it, the muscles it trains, the
/// session's picture, then each exercise with its own thumbnail, its sets and
/// reps, and the button that opens it. Start is pinned to the bottom.
///
/// The session is the one the server holds for today. With no [controller] the
/// screen is the demo build and says so rather than inventing a session.
class PushDayScreen extends StatelessWidget {
  const PushDayScreen({
    super.key,
    this.controller,
    this.onOpenExercise,
  });

  final HomeCubit? controller;

  /// Opens one exercise of the session. Null in a capture, which taps nothing.
  final void Function(WorkoutExercise exercise)? onOpenExercise;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    if (c == null) return _body(context, null, null);
    return BlocBuilder<HomeCubit, HomeState>(
      bloc: c,
      builder: (_, state) => _body(context, c, state),
    );
  }

  Widget _body(BuildContext context, HomeCubit? c, HomeState? state) {
    final l = AppLocalizations.of(context);
    final today = state?.overview?.today;
    final coach = state?.overview?.coach?.name;
    final busy = state?.busy ?? false;
    final failed = state?.failure != null;
    final arabic = Localizations.localeOf(context).languageCode == 'ar';
    // The session carries no picture of its own, so the hero is the picture of
    // the movement the session opens with, and never a stock photo of something
    // that is not in it.
    final hero = today?.exercises
        .map((e) => e.mediaUrl)
        .firstWhere((url) => url != null && url.isNotEmpty, orElse: () => null);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 10),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        BackChevron(
                            onTap: () => Navigator.of(context).maybePop()),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                today?.title ?? l.pushDayTitle,
                                maxLines: 2,
                                // The reference's display face: wide, italic,
                                // condensed. screenTitle already is it.
                                style: AppTypography.screenTitle.copyWith(
                                  fontSize: 30,
                                  height: 0.95,
                                ),
                              ),
                              const SizedBox(height: 5),
                              Text(l.coachLine(coach ?? l.homeNoCoachYet),
                                  style: AppTypography.subtitle
                                      .copyWith(fontSize: 12.5)),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    if (today != null && today.focus.isNotEmpty)
                      // Wrapped, not scrolled: a chip is never cut at the edge
                      // of the screen in either language.
                      Wrap(
                        spacing: 10,
                        runSpacing: 8,
                        children: [
                          for (final code in today.focus)
                            AppChip(
                                label: muscleName(l, code, arabic: arabic),
                                accent: true),
                        ],
                      ),
                    if (today != null && today.focus.isNotEmpty)
                      const SizedBox(height: 14),
                    if (hero != null)
                      ClipRRect(
                        borderRadius: BorderRadius.circular(18),
                        child: Image.network(
                          hero,
                          width: double.infinity,
                          height: 196,
                          fit: BoxFit.cover,
                          // A picture that does not load leaves the frame's own
                          // surface, never a broken icon.
                          errorBuilder: (_, __, ___) => Container(
                            height: 196,
                            color: AppColors.surface,
                          ),
                        ),
                      )
                    else
                      Container(
                        height: 196,
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: AppColors.hairline),
                        ),
                        child: const Center(
                          child: Icon(Icons.fitness_center_rounded,
                              size: 34, color: AppColors.textMuted),
                        ),
                      ),
                    const SizedBox(height: 14),
                    if (busy)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 32),
                        child: Center(
                            child: CircularProgressIndicator(strokeWidth: 2)),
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
                            for (var i = 0;
                                i < today.exercises.length;
                                i++) ...[
                              _row(context, today.exercises[i]),
                              if (i != today.exercises.length - 1)
                                const Divider(
                                    color: AppColors.hairline, height: 1),
                            ],
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// The name as the row draws it: the whole thing, and when it is still too
  /// long the parenthetical goes rather than the words being cut.
  String rowTitle(BuildContext context, WorkoutExercise exercise) {
    final ar = exercise.nameAr;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final name =
        (isArabic && ar != null && ar.trim().isNotEmpty ? ar : exercise.name)
            .trim();
    if (name.length <= 24) return name;
    final withoutParens =
        name.replaceAll(RegExp(r'\s*[\(\[][^\)\]]*[\)\]]'), '').trim();
    return withoutParens.isEmpty ? name : withoutParens;
  }

  /// "4 جولات × 8-12 تكرار" when the coach wrote a range, and the plain number
  /// when he wrote one. The number is never guessed from a range.
  String _setsLine(AppLocalizations l, WorkoutExercise exercise) {
    final n = int.tryParse(exercise.reps.trim());
    // The range is two numbers with a dash: in an Arabic line the bidi
    // algorithm swaps them unless they are isolated, so 6-8 stays 6-8.
    return n == null
        ? l.setsByRepsText(
            exercise.sets,
            '\u200E${exercise.reps.trim().isEmpty ? '-' : exercise.reps.trim()}\u200E',
          )
        : l.setsByReps(exercise.sets, n);
  }

  Widget _row(BuildContext context, WorkoutExercise exercise) {
    final l = AppLocalizations.of(context);
    final picture = exercise.mediaUrl;
    final open = onOpenExercise;
    return GestureDetector(
      // The whole row is the way in, not only the button at its end.
      onTap: open == null ? null : () => open(exercise),
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(11),
              child: picture != null && picture.isNotEmpty
                  ? Image.network(picture,
                      width: 48,
                      height: 48,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) =>
                          _tile(exercise, picture: true))
                  : _tile(exercise, picture: false),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Never an ellipsis: a name wraps to two lines and the row grows.
                  ScriptText(rowTitle(context, exercise),
                      style: AppTypography.title
                          .copyWith(fontSize: 14, letterSpacing: -0.2),
                      maxLines: 2),
                  const SizedBox(height: 3),
                  Text(_setsLine(l, exercise),
                      style: AppTypography.subtitle.copyWith(fontSize: 12)),
                ],
              ),
            ),
            const SizedBox(width: 8),
            // The play button opens the exercise, which is what the clip belongs
            // to: it never pretends to play something the row does not hold.
            GestureDetector(
              onTap: open == null ? null : () => open(exercise),
              behavior: HitTestBehavior.opaque,
              child: Container(
                width: 34,
                height: 34,
                decoration: const BoxDecoration(
                    color: AppColors.red, shape: BoxShape.circle),
                child: const Icon(Icons.play_arrow_rounded,
                    size: 22, color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// The neutral tile: the exercise's own initial, in the row's style, used when
  /// the catalogue has no picture for it.
  Widget _tile(WorkoutExercise exercise, {required bool picture}) {
    final initial =
        exercise.name.trim().isEmpty ? '?' : exercise.name.trim()[0];
    return Container(
      width: 48,
      height: 48,
      alignment: Alignment.center,
      color: AppColors.surfaceRaised,
      child: Text(initial.toUpperCase(),
          style: AppTypography.title
              .copyWith(fontSize: 18, color: AppColors.textSecondary)),
    );
  }
}
