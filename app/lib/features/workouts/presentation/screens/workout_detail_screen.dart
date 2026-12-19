import 'package:flutter/material.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

import '../../../../core/state/controller.dart';
import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/load_states.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../data/datasources/api_workout_detail_source.dart';
import '../widgets/exercise_title.dart';

/// The plan day: the session the coach assigned, opened from home.
///
/// Reference: the session's name in condensed caps with the coach under it, the
/// body parts it trains as outlined pills, the first movement's own still, then
/// one row per exercise with its prescription, a tick he can mark as he goes and
/// the red play button that opens the movement, with Start workout pinned at the
/// bottom.
///
/// Every number on the page is the coach's: the sets, the reps and the still all
/// come from the assignment, and the tick is a real write to the session log.
/// There is no energy card: the API records no burned calories.
class WorkoutDetailScreen extends StatefulWidget {
  const WorkoutDetailScreen({
    super.key,
    required this.assignmentId,
    this.controller,
    this.onOpenExercise,
    this.photoAsset,
  });

  final String assignmentId;
  final WorkoutDetailController? controller;

  /// Opens one movement's own page, with what the coach prescribed for it.
  final void Function(DetailExercise exercise)? onOpenExercise;

  /// A photo bundled with the app, for a build with no network (a golden).
  final String? photoAsset;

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
    return AnimatedBuilder(
        animation: controller, builder: (context, _) => _body());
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
                    const Icon(Icons.cloud_off_rounded,
                        size: 34, color: AppColors.red),
                    const SizedBox(height: 12),
                    Text(l.workoutFailed, textAlign: TextAlign.center),
                    const SizedBox(height: 14),
                    TextButton(
                        onPressed: controller.load, child: Text(l.retry)),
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
              title: l.workoutGone,
              body: l.nothingScheduled,
              action: TextButton(
                onPressed: controller.load,
                child: Text(l.retry,
                    style: AppTypography.label
                        .copyWith(fontSize: 13, color: AppColors.red)),
              ),
            ),
          ),
        ),
      );
    }
    final exercises = detail?.exercises ?? const <DetailExercise>[];
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 20),
                children: [
                  _labelPill(l.workoutPlanLabel),
                  const SizedBox(height: 24),
                  _titleBlock(detail),
                  const SizedBox(height: 14),
                  if (_bodyParts(detail).isNotEmpty)
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final part in _bodyParts(detail))
                          _outlinePill(part),
                      ],
                    ),
                  const SizedBox(height: 16),
                  _hero(exercises),
                  const SizedBox(height: 14),
                  if (exercises.isEmpty)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: AppColors.hairline),
                      ),
                      child: Text(l.sessionEmptyBody,
                          style: AppTypography.subtitle
                              .copyWith(fontSize: 12.5, height: 1.4)),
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
                          for (var i = 0; i < exercises.length; i++) ...[
                            _row(exercises[i]),
                            if (i != exercises.length - 1)
                              const Divider(
                                  height: 1,
                                  thickness: 1,
                                  color: AppColors.hairline),
                          ],
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// The name of the session with the coach under it, and the way back.
  Widget _titleBlock(WorkoutDetail? detail) {
    final l = AppLocalizations.of(context);
    final title = (detail?.title ?? '').trim();
    final coach = detail?.coachName?.trim();
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: GestureDetector(
            onTap: () => Navigator.of(context).maybePop(),
            child: Icon(
                Directionality.of(context) == TextDirection.rtl
                    ? Icons.chevron_right
                    : Icons.chevron_left,
                size: 26,
                color: Colors.white),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ScriptText(
                // The reference sets the name in caps: Latin only, since Arabic
                // has no case and upper-casing it changes nothing but the join.
                ScriptText.isLatin(title) ? title.toUpperCase() : title,
                style: AppTypography.heroTitle
                    .copyWith(fontSize: 34, height: 1.0, letterSpacing: -0.5),
              ),
              if (coach != null && coach.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(l.coachLine(coach),
                    style: AppTypography.subtitle.copyWith(
                        fontSize: 13.5, color: AppColors.textSecondary)),
              ],
            ],
          ),
        ),
      ],
    );
  }

  /// The body parts the day trains, from its own rows, in the coach's order.
  List<String> _bodyParts(WorkoutDetail? detail) {
    final arabic = Localizations.localeOf(context).languageCode == 'ar';
    final out = <String>[];
    for (final exercise in detail?.exercises ?? const <DetailExercise>[]) {
      final part = arabic
          ? (exercise.bodyPartAr?.trim().isNotEmpty == true
              ? exercise.bodyPartAr!.trim()
              : exercise.bodyPart?.trim())
          : exercise.bodyPart?.trim();
      if (part == null || part.isEmpty) continue;
      final label = ScriptText.isLatin(part) ? displayExerciseName(part) : part;
      if (!out.contains(label)) out.add(label);
    }
    return out.take(4).toList(growable: false);
  }

  /// The first movement's own still, the same drawing the row under it shows.
  Widget _hero(List<DetailExercise> exercises) {
    final still = exercises.isEmpty ? null : exercises.first.mediaUrl;
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: AspectRatio(
        aspectRatio: 16 / 10,
        child: still != null
            ? Image.network(still,
                fit: BoxFit.cover,
                // A still that does not load leaves a drawn panel rather than a
                // band of nothing above the session.
                errorBuilder: (_, __, ___) => _heroFallback(),
                loadingBuilder: (context, child, progress) =>
                    progress == null ? child : _heroFallback())
            : widget.photoAsset != null
                ? Image.asset(widget.photoAsset!, fit: BoxFit.cover)
                : Image.asset('assets/images/hero_workout_plan.jpg',
                    fit: BoxFit.cover),
      ),
    );
  }

  /// What the hero shows when its still is missing or slow: the club's own
  /// gradient with the movement's symbol, so the page never opens on a void.
  Widget _heroFallback() => Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF3A0C0E), AppColors.surfaceDeep],
          ),
        ),
        alignment: Alignment.center,
        child: const Icon(Icons.fitness_center_rounded,
            size: 34, color: Color(0x66FFFFFF)),
      );

  Widget _row(DetailExercise exercise) {
    final l = AppLocalizations.of(context);
    final arabic = Localizations.localeOf(context).languageCode == 'ar';
    final raw = arabic && (exercise.nameAr?.trim().isNotEmpty ?? false)
        ? exercise.nameAr!.trim()
        : exercise.name;
    final name = ScriptText.isLatin(raw) ? displayExerciseName(raw) : raw;
    return InkWell(
      onTap: () => widget.onOpenExercise?.call(exercise),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Container(
                width: 54,
                height: 54,
                color: AppColors.surfaceAlt,
                child: exercise.mediaUrl == null
                    ? const Icon(Icons.fitness_center_rounded,
                        size: 20, color: AppColors.textDim)
                    : Image.network(exercise.mediaUrl!,
                        fit: BoxFit.cover,
                        // A still that fails falls back to the symbol instead of
                        // an empty dark square next to the movement.
                        errorBuilder: (_, __, ___) => const Icon(
                            Icons.fitness_center_rounded,
                            size: 20,
                            color: AppColors.textDim),
                        loadingBuilder: (context, child, progress) =>
                            progress == null
                                ? child
                                : const Icon(Icons.fitness_center_rounded,
                                    size: 20, color: AppColors.textDim)),
              ),
            ),
            const SizedBox(width: 12),
            // The name takes the height it needs; the prescription sits under
            // it rather than squeezing it to an ellipsis.
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ScriptText(name,
                      softWrap: true,
                      style: AppTypography.title.copyWith(
                          fontSize: 16, height: 1.25, color: Colors.white)),
                  const SizedBox(height: 4),
                  Text(l.setsRepsFull(exercise.sets, exercise.reps),
                      style: AppTypography.caption.copyWith(
                          fontSize: 11.5, color: AppColors.textMuted)),
                ],
              ),
            ),
            const SizedBox(width: 12),
            GestureDetector(
              onTap: () => widget.onOpenExercise?.call(exercise),
              child: Container(
                width: 42,
                height: 42,
                decoration: const BoxDecoration(
                    color: AppColors.red, shape: BoxShape.circle),
                child: const Icon(Icons.play_arrow_rounded,
                    size: 26, color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// The eyebrow over the title.
  Widget _labelPill(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.hairline),
      ),
      child: Text(label,
          style: AppTypography.label.copyWith(
              fontSize: 10.5,
              color: AppColors.textSecondary,
              letterSpacing: 0.4)),
    );
  }

  Widget _outlinePill(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.red, width: 1.2),
      ),
      child: ScriptText(label,
          style:
              AppTypography.label.copyWith(fontSize: 12, color: AppColors.red)),
    );
  }
}
