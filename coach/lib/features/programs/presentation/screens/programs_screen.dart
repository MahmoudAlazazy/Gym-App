import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/app_chip.dart';
import '../../../../core/ui/widgets/load_states.dart';
import '../../../../core/ui/widgets/row_chevron.dart';
import '../../../../core/ui/widgets/screen_header.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../../../core/utils/date_labels.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../../programs/di/programs_module.dart';
import '../../../sessions/di/sessions_module.dart';
import '../../../sessions/domain/coach_session.dart';
import '../../../sessions/presentation/screens/session_editor_screen.dart';
import '../../../sessions/presentation/sessions_cubit.dart';
import '../../domain/training_program.dart';
import '../programs_cubit.dart';
import '../programs_tab_cubit.dart';
import 'program_editor_screen.dart';

/// The coach's library: the programs he wrote and the sessions they are built
/// from. One screen with two sides, because a program is a grid of sessions and
/// a coach moves between the two constantly.
class ProgramsScreen extends StatefulWidget {
  const ProgramsScreen({super.key, this.initialIndex = 0});

  final int initialIndex;

  @override
  State<ProgramsScreen> createState() => _ProgramsScreenState();
}

class _ProgramsScreenState extends State<ProgramsScreen> {
  late final ProgramsTabCubit _tab = ProgramsTabCubit(initialIndex: widget.initialIndex);
  ProgramsCubit? _programs;
  SessionsCubit? _sessions;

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
    _tab.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return BlocBuilder<ProgramsTabCubit, ProgramsTabState>(
      bloc: _tab,
      builder: (context, tab) => _screen(l, tab),
    );
  }

  Widget _screen(AppLocalizations l, ProgramsTabState tab) {
    return Scaffold(
      backgroundColor: AppColors.background,
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.red,
        foregroundColor: Colors.white,
        onPressed: () => tab.index == 0 ? _newProgram(context) : _newSession(context),
        child: const Icon(Icons.add, size: 26),
      ),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 6, 16, 0),
              child: Row(
                children: [
                  // The two pills under the title are the only switch this
                  // screen needs; the way out is a plain back arrow, not a
                  // second chevron-shaped control beside them.
                  BackChevron(onTap: () => Navigator.of(context).maybePop()),
                  const SizedBox(width: 4),
                  ScriptText(l.programsTitle,
                      style: AppTypography.screenTitleFor(Directionality.of(context))
                          .copyWith(fontSize: 24)),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: Row(
                children: [
                  AppChip(
                    label: l.programsTitle,
                    selected: tab.index == 0,
                    onTap: _tab.showPrograms,
                  ),
                  const SizedBox(width: 8),
                  AppChip(
                    label: l.sessionsTitle,
                    selected: tab.index == 1,
                    onTap: _tab.showSessions,
                  ),
                ],
              ),
            ),
            Expanded(
              child: tab.index == 0 ? _programsList(l) : _sessionsList(l),
            ),
          ],
        ),
      ),
    );
  }

  Widget _programsList(AppLocalizations l) {
    final controller = _programs;
    if (controller == null) return const SizedBox.shrink();
    return BlocBuilder<ProgramsCubit, ProgramsState>(
      bloc: controller,
      builder: (context, _) {
        if (controller.hasFailed) {
          return Center(
            child: LoadErrorState(
              title: l.loadErrorTitle,
              message: l.loadErrorBody,
              retryLabel: l.retry,
              onRetry: controller.busy ? null : controller.load,
            ),
          );
        }
        if (controller.programs.isEmpty) {
          return Center(
            child: EmptyState(
              icon: Icons.calendar_view_week_outlined,
              title: l.programsTitle,
              body: l.programsEmpty,
              action: TextButton(
                onPressed: () => _newProgram(context),
                child: ScriptText(l.newProgram,
                    style: AppTypography.label.copyWith(fontSize: 13, color: AppColors.red)),
              ),
            ),
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 90),
          itemCount: controller.programs.length,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (context, index) => _programCard(l, controller.programs[index]),
        );
      },
    );
  }

  Widget _programCard(AppLocalizations l, TrainingProgram program) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => ProgramEditorScreen(program: program)),
      ),
      child: Container(
        padding: const EdgeInsets.fromLTRB(15, 14, 15, 14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.hairline),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: ScriptText(program.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.title.copyWith(fontSize: 16)),
                ),
                const RowChevron(),
              ],
            ),
            const SizedBox(height: 8),
            // One fact per widget, laid out by the direction, never one string
            // with separators: a single Arabic string mixing digits and words
            // lets the bidi algorithm attach each number to the wrong noun, and
            // the card then reads "12 weeks, 4 training days" for a program that
            // is 4 weeks and 12 training days.
            Row(
              // The direction is the app's, not a fixed one: the facts lay out
              // right to left in Arabic and left to right in English.
              textDirection: Directionality.of(context),
              children: [
                Flexible(child: _fact(l.weeksCount(program.weeks))),
                _separator(),
                Flexible(child: _fact(l.programDaysCount(program.trainingDays))),
                if (program.assignedClients > 0) ...[
                  _separator(),
                  Flexible(child: _fact(l.assignedClients(program.assignedClients))),
                ],
              ],
            ),
            if (program.days.isNotEmpty) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  const Icon(Icons.event_repeat_outlined, size: 13, color: AppColors.textDim),
                  const SizedBox(width: 6),
                  Expanded(
                    child: ScriptText(
                      l.trainingWeekdays(_weekdaysOf(l, program)),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.caption.copyWith(fontSize: 10.5),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _fact(String text) => ScriptText(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AppTypography.caption.copyWith(fontSize: 10.5),
      );

  Widget _separator() => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: Text('·',
            style: AppTypography.caption.copyWith(fontSize: 10.5, color: AppColors.textDim)),
      );

  /// The weekdays the program actually trains on, read from week one of its
  /// grid. A program with no days says so instead of drawing an empty bar.
  String _weekdaysOf(AppLocalizations l, TrainingProgram program) {
    final days = <String>[
      for (var weekday = 1; weekday <= 7; weekday++)
        if (!program.dayAt(1, weekday).isRest) DateLabels.weekday(l, weekday),
    ];
    return days.isEmpty ? l.noTrainingDays : days.join(' · ');
  }

  Widget _sessionsList(AppLocalizations l) {
    final controller = _sessions;
    if (controller == null) return const SizedBox.shrink();
    return BlocBuilder<SessionsCubit, SessionsState>(
      bloc: controller,
      builder: (context, _) {
        if (controller.hasFailed) {
          return Center(
            child: LoadErrorState(
              title: l.loadErrorTitle,
              message: l.loadErrorBody,
              retryLabel: l.retry,
              onRetry: controller.busy ? null : controller.load,
            ),
          );
        }
        if (controller.sessions.isEmpty) {
          return Center(
            child: EmptyState(
              icon: Icons.fitness_center_rounded,
              title: l.sessionsTitle,
              body: l.sessionsEmpty,
              action: TextButton(
                onPressed: () => _newSession(context),
                child: ScriptText(l.newSession,
                    style: AppTypography.label.copyWith(fontSize: 13, color: AppColors.red)),
              ),
            ),
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 90),
          itemCount: controller.sessions.length,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (context, index) => _sessionCard(l, controller.sessions[index]),
        );
      },
    );
  }

  Widget _sessionCard(AppLocalizations l, CoachSession session) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => SessionEditorScreen(session: session)),
      ),
      child: Container(
        padding: const EdgeInsets.fromLTRB(15, 14, 15, 14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.hairline),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: const Color(0x1AE6171F),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.fitness_center_rounded, size: 18, color: AppColors.red),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ScriptText(session.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.title.copyWith(fontSize: 15)),
                  const SizedBox(height: 4),
                  ScriptText(
                    '${l.exerciseCount(session.exerciseCount)} · ${l.setsCount(session.totalSets)}',
                    style: AppTypography.caption.copyWith(fontSize: 10.5),
                  ),
                ],
              ),
            ),
            if (session.assignedThisWeek > 0)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.surfaceRaised,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: ScriptText(l.assignmentsThisWeek(session.assignedThisWeek),
                    style: AppTypography.caption.copyWith(fontSize: 9.5)),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _newProgram(BuildContext context) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const ProgramEditorScreen()),
    );
    await _programs?.load();
  }

  Future<void> _newSession(BuildContext context) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const SessionEditorScreen()),
    );
    await _sessions?.load();
  }
}
