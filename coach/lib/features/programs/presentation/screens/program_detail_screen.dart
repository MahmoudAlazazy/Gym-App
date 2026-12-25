import 'package:flutter/material.dart';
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
import '../../../../core/ui/widgets/network_photo.dart';

part 'program_detail_screen_sections.dart';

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
            : NetworkPhoto(
                url: '${ApiConfig.normalizedBaseUrl}$path',
                fit: BoxFit.cover,
                decodeWidth:
                    (40 * MediaQuery.of(context).devicePixelRatio).round(),
                placeholder: Container(color: AppColors.surfaceAlt),
                fallback: Container(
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

  Future<void> _openEditor(BuildContext context, TrainingProgram program) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => ProgramEditorScreen(program: program)),
    );
    await _programs?.load();
  }
}
