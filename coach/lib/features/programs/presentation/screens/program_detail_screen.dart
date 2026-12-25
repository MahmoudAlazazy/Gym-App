import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/network/api_config.dart';
import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/load_states.dart';
import '../../../../core/ui/widgets/screen_header.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../../programs/di/programs_module.dart';
import '../../../sessions/di/sessions_module.dart';
import '../../../sessions/domain/coach_session.dart';
import '../../../sessions/presentation/sessions_cubit.dart';
import '../../../sessions/presentation/widgets/assign_sheet.dart';
import '../../domain/training_program.dart';
import '../programs_cubit.dart';
import 'program_editor_screen.dart';

/// One program, week by week, as a timeline of its training days.
///
/// The week's days run down a rail; the day the coach opens shows its exercises
/// with the catalogue's own picture, the sets and reps the coach typed and the
/// rest between sets. Nothing is summarised into a percentage: the API carries
/// no per-plan progress, so the screen shows the work itself.
class ProgramDetailScreen extends StatefulWidget {
  const ProgramDetailScreen({super.key, required this.programId});

  final String programId;

  @override
  State<ProgramDetailScreen> createState() => _ProgramDetailScreenState();
}

class _ProgramDetailScreenState extends State<ProgramDetailScreen> {
  ProgramsCubit? _programs;
  SessionsCubit? _sessions;
  int _week = 1;
  int? _openDay;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_programs != null) return;
    _programs = programsContainer<ProgramsCubit>()..load();
    _sessions = sessionsContainer<SessionsCubit>()..load();
  }

  @override
  void dispose() {
    _programs?.close();
    _sessions?.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final programs = _programs;
    final sessions = _sessions;
    if (programs == null || sessions == null) return const SizedBox.shrink();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: BlocBuilder<ProgramsCubit, ProgramsState>(
        bloc: programs,
        builder: (context, _) {
          final program = _program(programs.programs);
          if (program == null) {
            if (programs.busy || sessions.busy) {
              return const Center(
                child: SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.red),
                ),
              );
            }
            return Center(
              child: LoadErrorState(
                title: l.loadErrorTitle,
                message: l.loadErrorBody,
                retryLabel: l.retry,
                onRetry: () {
                  programs.load();
                  sessions.load();
                },
              ),
            );
          }
          return SafeArea(
            child: Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: EdgeInsets.zero,
                    children: [
                      _cover(l, program),
                      _weekBar(l, program),
                      _timeline(l, program, sessions.sessions),
                      const SizedBox(height: 18),
                    ],
                  ),
                ),
                _footer(l, program),
              ],
            ),
          );
        },
      ),
    );
  }

  TrainingProgram? _program(List<TrainingProgram> all) {
    for (final program in all) {
      if (program.id == widget.programId) return program;
    }
    return null;
  }

  /// The session behind a program day, matched on the id the grid stores.
  CoachSession? _sessionFor(List<CoachSession> sessions, ProgramDay day) {
    final id = day.workoutId;
    if (id == null) return null;
    for (final session in sessions) {
      if (session.id == id) return session;
    }
    return null;
  }

  // ---------------------------------------------------------------- the cover

  Widget _cover(AppLocalizations l, TrainingProgram program) {
    final week = _week;
    return SizedBox(
      height: 168,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(_artwork(program), fit: BoxFit.cover),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0x88050505), Color(0x44050505), Color(0xE6050505), Color(0xFF050505)],
                stops: [0, 0.35, 0.85, 1],
              ),
            ),
          ),
          Positioned(
            top: 8,
            left: 8,
            right: 8,
            child: Row(
              children: [
                BackChevron(onTap: () => Navigator.of(context).maybePop()),
                const Spacer(),
                IconButton(
                  tooltip: l.plansSortTooltip,
                  onPressed: () => _openEditor(context, program),
                  icon: const Icon(Icons.more_horiz_rounded, size: 22, color: AppColors.textPrimary),
                ),
              ],
            ),
          ),
          Positioned(
            left: 16,
            right: 16,
            bottom: 12,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    _statusPill(l, program.isActive),
                    const SizedBox(width: 8),
                    // The pill is a fixed width; the line beside it is not, and
                    // at a narrow phone it ran 39 pixels past the edge.
                    Flexible(
                      child: ScriptText(
                        '${l.plansWeeks(program.weeks)} · ${l.plansDaysPerWeek(program.daysPerWeek)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.caption.copyWith(fontSize: 10.5, color: AppColors.textSecondary),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ScriptText(
                  program.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.screenTitleUpright.copyWith(fontSize: 22, height: 1.08),
                ),
                const SizedBox(height: 6),
                ScriptText(
                  l.weekOfProgram(week, program.weeks),
                  style: AppTypography.caption.copyWith(fontSize: 11, color: AppColors.textDim),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _statusPill(AppLocalizations l, bool isActive) {
    final color = isActive ? AppColors.greenBright : AppColors.textSecondary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.background.withValues(alpha: 0.75),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(isActive ? Icons.check_circle_rounded : Icons.block_rounded, size: 11, color: color),
          const SizedBox(width: 5),
          Text(
            isActive ? l.plansFilterActive : l.plansFilterExpired,
            style: AppTypography.label.copyWith(fontSize: 9.5, color: color),
          ),
        ],
      ),
    );
  }

  /// A program has no picture of its own, so the cover borrows one of the app's
  /// own photographs, chosen from the id so it stays put between visits.
  String _artwork(TrainingProgram program) {
    const artwork = <String>[
      'assets/images/gym_bg.jpg',
      'assets/images/coach_hero.jpg',
      'assets/images/coach_card.jpg',
      'assets/images/coach_bg.png',
    ];
    return artwork[program.id.hashCode.abs() % artwork.length];
  }

  // ------------------------------------------------------------- the week bar

  Widget _weekBar(AppLocalizations l, TrainingProgram program) {
    final canGoBack = _week > 1;
    final canGoOn = _week < program.weeks;
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      height: 42,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      decoration: BoxDecoration(
        color: const Color(0xFF0E0E0E),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: AppColors.hairline),
      ),
      child: Row(
        children: [
          _weekArrow(Icons.chevron_left_rounded, canGoBack, () => setState(() => _week--)),
          Expanded(
            child: Center(
              child: Text(
                l.weekOfProgram(_week, program.weeks),
                style: AppTypography.label.copyWith(fontSize: 11.5, color: AppColors.textPrimary),
              ),
            ),
          ),
          _weekArrow(Icons.chevron_right_rounded, canGoOn, () => setState(() => _week++)),
        ],
      ),
    );
  }

  Widget _weekArrow(IconData icon, bool enabled, VoidCallback onTap) {
    return GestureDetector(
      onTap: enabled ? onTap : null,
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: 30,
        height: 30,
        decoration: BoxDecoration(color: AppColors.surfaceAlt, borderRadius: BorderRadius.circular(9)),
        child: Icon(icon, size: 17, color: enabled ? AppColors.textPrimary : AppColors.textDim),
      ),
    );
  }

  // --------------------------------------------------------------- the rail

  Widget _timeline(AppLocalizations l, TrainingProgram program, List<CoachSession> sessions) {
    final days = [
      for (final day in program.days)
        if (day.weekIndex == _week && !day.isRest) day,
    ]..sort((a, b) => a.dayOfWeek.compareTo(b.dayOfWeek));

    if (days.isEmpty) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 22, 16, 0),
        child: ScriptText(
          l.programNoDays,
          style: AppTypography.subtitle.copyWith(fontSize: 13, color: AppColors.textDim),
        ),
      );
    }

    final open = _openDay ?? days.first.dayOfWeek;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Stack(
        children: [
          Positioned(
            left: 10.5,
            top: 12,
            bottom: 10,
            child: Container(width: 1.5, color: AppColors.hairlineStrong),
          ),
          Column(
            children: [
              for (final day in days) ...[
                _node(l, program, sessions, day, open == day.dayOfWeek),
                const SizedBox(height: 14),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _node(
    AppLocalizations l,
    TrainingProgram program,
    List<CoachSession> sessions,
    ProgramDay day,
    bool open,
  ) {
    final session = _sessionFor(sessions, day);
    final exercises = session?.exercises ?? const <SessionExercise>[];
    final title = day.workoutTitle ?? day.label ?? l.restDay;
    final minutes = session?.durationMinutes;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GestureDetector(
          onTap: () => setState(() => _openDay = open ? -1 : day.dayOfWeek),
          behavior: HitTestBehavior.opaque,
          child: Container(
            width: 22,
            height: 22,
            decoration: BoxDecoration(
              color: open ? AppColors.red : AppColors.surface,
              shape: BoxShape.circle,
              border: Border.all(color: open ? AppColors.red : AppColors.hairlineStrong),
              boxShadow: open ? const [BoxShadow(color: AppColors.redGlow, blurRadius: 12, spreadRadius: 1)] : null,
            ),
            child: Center(
              child: Text(
                '${day.dayOfWeek}',
                style: AppTypography.label.copyWith(fontSize: 10, color: open ? Colors.white : AppColors.textSecondary),
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: GestureDetector(
            onTap: () => setState(() => _openDay = open ? -1 : day.dayOfWeek),
            behavior: HitTestBehavior.opaque,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ScriptText(
                  title,
                  maxLines: 2,
                  style: AppTypography.title.copyWith(fontSize: 13.5, color: AppColors.textPrimary),
                ),
                const SizedBox(height: 3),
                ScriptText(
                  [
                    _weekday(l, day.dayOfWeek),
                    if (exercises.isNotEmpty) l.programExercisesCount(exercises.length),
                    if (minutes != null) l.durationMinutes(minutes),
                  ].join(' · '),
                  style: AppTypography.caption.copyWith(fontSize: 10, color: AppColors.textSecondary),
                ),
                if (open && exercises.isNotEmpty) ...[
                  const SizedBox(height: 9),
                  _exerciseCard(l, exercises),
                ],
                if (open && exercises.isEmpty) ...[
                  const SizedBox(height: 6),
                  ScriptText(
                    l.programNoDays,
                    style: AppTypography.caption.copyWith(fontSize: 10, color: AppColors.textDim),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _exerciseCard(AppLocalizations l, List<SessionExercise> exercises) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF101010),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.hairline),
      ),
      child: Column(
        children: [
          for (var i = 0; i < exercises.length; i++)
            Container(
              padding: const EdgeInsets.fromLTRB(8, 7, 10, 7),
              decoration: BoxDecoration(
                border: i == 0
                    ? null
                    : const Border(top: BorderSide(color: AppColors.hairline, width: 1)),
              ),
              child: Row(
                children: [
                  _thumb(context, exercises[i]),
                  const SizedBox(width: 9),
                  Expanded(
                    child: ScriptText(
                      exercises[i].name,
                      maxLines: 2,
                      style: AppTypography.bodyText.copyWith(fontSize: 11, color: AppColors.textPrimary),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${exercises[i].sets} × ${exercises[i].reps}',
                    style: AppTypography.stat.copyWith(fontSize: 12, color: AppColors.textPrimary),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 42,
                    child: Text(
                      l.programRestShort(exercises[i].restSeconds),
                      textAlign: TextAlign.right,
                      style: AppTypography.caption.copyWith(fontSize: 8.5, color: AppColors.textDim),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  /// The exercise's own catalogue picture. A row with no catalogue entry keeps
  /// an empty tile: a borrowed photo would be a different exercise.
  Widget _thumb(BuildContext context, SessionExercise exercise) {
    final path = exercise.mediaPath;
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: SizedBox(
        width: 40,
        height: 40,
        child: path == null || path.isEmpty
            ? Container(
                color: AppColors.surfaceAlt,
                child: const Icon(Icons.image_not_supported_outlined, size: 15, color: AppColors.textDim),
              )
            : CachedNetworkImage(
                imageUrl: '${ApiConfig.normalizedBaseUrl}$path',
                fit: BoxFit.cover,
                memCacheWidth:
                    (40 * MediaQuery.of(context).devicePixelRatio).round(),
                placeholder: (context, url) => Container(color: AppColors.surfaceAlt),
                errorWidget: (context, url, error) => Container(
                  color: AppColors.surfaceAlt,
                  child: const Icon(Icons.image_not_supported_outlined, size: 15, color: AppColors.textDim),
                ),
              ),
      ),
    );
  }

  String _weekday(AppLocalizations l, int dayOfWeek) {
    switch (dayOfWeek) {
      case DateTime.monday:
        return l.weekdayMon;
      case DateTime.tuesday:
        return l.weekdayTue;
      case DateTime.wednesday:
        return l.weekdayWed;
      case DateTime.thursday:
        return l.weekdayThu;
      case DateTime.friday:
        return l.weekdayFri;
      case DateTime.saturday:
        return l.weekdaySat;
      default:
        return l.weekdaySun;
    }
  }

  // ---------------------------------------------------------------- the foot

  Widget _footer(AppLocalizations l, TrainingProgram program) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
      decoration: const BoxDecoration(
        color: AppColors.background,
        border: Border(top: BorderSide(color: AppColors.hairline, width: 1)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${program.assignedClients}',
                  style: AppTypography.stat.copyWith(fontSize: 16, color: AppColors.textPrimary),
                ),
                const SizedBox(height: 3),
                ScriptText(
                  l.plansAssignedTo(program.assignedClients),
                  maxLines: 2,
                  style: AppTypography.caption.copyWith(fontSize: 9.5, color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
          // The two buttons and the count share one row. At a narrow phone the
          // labels ran 63 pixels past the edge, so each button can shrink and
          // its label scales down instead of overflowing.
          Flexible(
            child: GestureDetector(
              onTap: () => AssignSheet.show(context),
              child: Container(
                height: 40,
                padding: const EdgeInsets.symmetric(horizontal: 15),
                decoration:
                    BoxDecoration(color: AppColors.red, borderRadius: BorderRadius.circular(12)),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.add_rounded, size: 16, color: Colors.white),
                    const SizedBox(width: 6),
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          l.programAssignClient,
                          style: AppTypography.label.copyWith(fontSize: 11.5, color: Colors.white),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 9),
          Flexible(
            child: GestureDetector(
              onTap: () => _openEditor(context, program),
              child: Container(
                height: 40,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  color: AppColors.surfaceAlt,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.hairlineStrong),
                ),
                child: Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      l.programEdit,
                      style: AppTypography.label.copyWith(fontSize: 11.5, color: AppColors.textPrimary),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openEditor(BuildContext context, TrainingProgram program) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => ProgramEditorScreen(program: program)),
    );
    await _programs?.load();
  }
}
