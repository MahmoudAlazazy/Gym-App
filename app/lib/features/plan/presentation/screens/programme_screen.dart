import 'package:flutter/material.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';
import '../../../../core/state/controller.dart';
import '../../../../core/ui/widgets/load_states.dart';
import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../../../core/utils/formatters.dart';
import '../../data/datasources/api_programme_source.dart';

/// The programme the coach built and sent: its days, and the exercises in each
/// of those days, in the order the coach set them.
///
/// Opened from VIEW PLAN on a workout, so the client can see the whole week the
/// session he is looking at belongs to rather than one session at a time.
class ProgrammeScreen extends StatefulWidget {
  const ProgrammeScreen({super.key, this.controller, this.onBack});

  final ProgrammeController? controller;
  final VoidCallback? onBack;

  @override
  State<ProgrammeScreen> createState() => _ProgrammeScreenState();
}

class ProgrammeController extends Controller {
  ProgrammeController(this._source);

  final ApiProgrammeSource? _source;

  Programme? _programme;
  Programme? get programme => _programme;
  bool get isDemo => _source == null;

  Future<void> load() async {
    final source = _source;
    if (source == null) return;
    await run(() async {
      _programme = await source.load();
    });
  }
}

class _ProgrammeScreenState extends State<ProgrammeScreen> {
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
    return AnimatedBuilder(animation: controller, builder: (context, _) => _body());
  }

  bool get _isArabic => Localizations.localeOf(context).languageCode == 'ar';

  Widget _body() {
    final l = AppLocalizations.of(context);
    final controller = widget.controller;
    final programme = controller?.programme;
    if (controller != null && programme == null) {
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
                    const Icon(Icons.cloud_off_rounded, size: 34, color: AppColors.red),
                    const SizedBox(height: 12),
                    Text(l.programmeFailed, textAlign: TextAlign.center),
                    const SizedBox(height: 14),
                    TextButton(onPressed: controller.load, child: Text(l.retry)),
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
              title: AppLocalizations.of(context).noProgramYet,
              body: AppLocalizations.of(context).nothingScheduled,
              action: TextButton(
                onPressed: controller.load,
                child: Text(AppLocalizations.of(context).retry,
                    style: AppTypography.label.copyWith(fontSize: 13, color: AppColors.red)),
              ),
            ),
          ),
        ),
      );
    }
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          children: [
            _header(l, programme),
            const SizedBox(height: 18),
            if (programme == null || programme.days.isEmpty)
              _empty(l)
            else
              for (final day in programme.days) ...[
                _dayCard(l, day),
                const SizedBox(height: 12),
              ],
          ],
        ),
      ),
    );
  }

  Widget _header(AppLocalizations l, Programme? programme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            GestureDetector(
              onTap: widget.onBack ?? () => Navigator.of(context).maybePop(),
              child: const Padding(
                padding: EdgeInsets.all(4),
                child: Icon(Icons.arrow_back_rounded, size: 22, color: AppColors.textPrimary),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              l.programmeLabel,
              style: AppTypography.label.copyWith(
                fontSize: 10.5,
                letterSpacing: _isArabic ? 0 : 2.4,
                fontWeight: FontWeight.w700,
                color: AppColors.red,
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        ScriptText(
          programme?.title.isNotEmpty == true ? programme!.title : l.programmeLabel,
          style: AppTypography.heroTitle.copyWith(fontSize: 26, height: 1.15, letterSpacing: 0),
          maxLines: 3,
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 10,
          runSpacing: 4,
          children: [
            if (programme != null)
              Text(
                l.weekOfProgram(programme.weekIndex, programme.weeks),
                style: AppTypography.subtitle.copyWith(fontSize: 12.5),
              ),
            if (programme?.coachName != null && programme!.coachName!.isNotEmpty)
              ScriptText(
                l.withCoach(programme.coachName!),
                style: AppTypography.subtitle.copyWith(fontSize: 12.5),
              ),
          ],
        ),
      ],
    );
  }

  Widget _empty(AppLocalizations l) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.hairline),
      ),
      child: Text(l.programmeEmpty, style: AppTypography.subtitle.copyWith(fontSize: 13)),
    );
  }

  Widget _dayCard(AppLocalizations l, ProgrammeDay day) {
    final monday = DateTime(2026, 1, 5);
    final date = monday.add(Duration(days: day.dayOfWeek - 1));
    final title = day.workoutTitle?.isNotEmpty == true ? day.workoutTitle! : (day.label ?? l.restDay);
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 13, 14, 14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                Formatters.weekdayShort(date, arabic: _isArabic).toUpperCase(),
                style: AppTypography.label.copyWith(
                  fontSize: 10.5,
                  letterSpacing: _isArabic ? 0 : 1.6,
                  fontWeight: FontWeight.w700,
                  color: AppColors.red,
                ),
              ),
              const Spacer(),
              if (day.exercises.isNotEmpty)
                Text(
                  l.exerciseCount(day.exercises.length),
                  style: AppTypography.subtitle.copyWith(fontSize: 11.5),
                ),
            ],
          ),
          const SizedBox(height: 6),
          ScriptText(
            title,
            style: AppTypography.title.copyWith(fontSize: 15.5, letterSpacing: 0, height: 1.3),
            maxLines: 2,
          ),
          if (day.exercises.isNotEmpty) ...[
            const SizedBox(height: 10),
            const Divider(color: AppColors.hairline, height: 1),
            for (var i = 0; i < day.exercises.length; i++) _exerciseRow(l, day.exercises[i], i + 1),
          ],
        ],
      ),
    );
  }

  Widget _exerciseRow(AppLocalizations l, ProgrammeExercise exercise, int number) {
    return Padding(
      padding: const EdgeInsets.only(top: 11),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 22,
            height: 22,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(7),
              border: Border.all(color: AppColors.hairline),
            ),
            child: Text('$number',
                style: AppTypography.label.copyWith(fontSize: 11, fontWeight: FontWeight.w700)),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ScriptText(
                  exercise.name,
                  style: AppTypography.title.copyWith(fontSize: 13.5, letterSpacing: 0, height: 1.25),
                  maxLines: 2,
                ),
                if (exercise.restSeconds != null && exercise.restSeconds! > 0) ...[
                  const SizedBox(height: 2),
                  Text(
                    l.restBetweenSets(exercise.restSeconds!),
                    style: AppTypography.subtitle.copyWith(fontSize: 11),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 10),
          Text(
            l.setsReps(exercise.sets, exercise.reps),
            style: AppTypography.label.copyWith(fontSize: 12.5, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}
