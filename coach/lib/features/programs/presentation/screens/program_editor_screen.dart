import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/coach_field.dart';
import '../../../../core/ui/widgets/primary_button.dart';
import '../../../../core/ui/widgets/screen_header.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../../../core/ui/widgets/section_card.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../../sessions/domain/coach_session.dart';
import '../../di/programs_module.dart';
import '../../domain/training_program.dart';
import '../program_draft_cubit.dart';
import '../program_editor_cubit.dart';
import '../programs_cubit.dart';
import '../widgets/program_day_row.dart';
import '../../../../core/observability/app_log.dart';

part 'program_editor_screen_sections.dart';

/// Writes a program: its name, its weeks, and which session each day carries.
///
/// A day with no session is a rest day, and that is stored as the absence of a
/// row rather than as a row that says "nothing", so the client's calendar and
/// the coach's grid cannot disagree about it.
class ProgramEditorScreen extends StatefulWidget {
  const ProgramEditorScreen({super.key, this.program});

  final TrainingProgram? program;

  @override
  State<ProgramEditorScreen> createState() => _ProgramEditorScreenState();
}

/// Sunday through Saturday. DateTime.monday is 1 and DateTime.sunday is 7, so
/// this is the week in display order, not in DateTime order.
const List<int> _weekOrder = [
  DateTime.sunday,
  DateTime.monday,
  DateTime.tuesday,
  DateTime.wednesday,
  DateTime.thursday,
  DateTime.friday,
  DateTime.saturday,
];

class _ProgramEditorScreenState extends State<ProgramEditorScreen> {
  final _title = TextEditingController();
  final _notes = TextEditingController();
  late final ProgramDraftCubit _draft = ProgramDraftCubit(program: widget.program);
  bool _loaded = false;
  ProgramEditorCubit? _cubit;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loaded) return;
    _loaded = true;
    // The editor's writes come from the programs feature's container, not from
    // the screen reaching into the scope for two repositories.
    _cubit = programsContainer<ProgramEditorCubit>();
    final program = widget.program;
    if (program != null) {
      _title.text = program.title;
      _notes.text = program.notes ?? '';
    }
    _loadSessions();
  }

  Future<void> _loadSessions() async {
    final sessions = await _cubit?.loadSessions() ?? const <CoachSession>[];
    if (!mounted) return;
    _draft.setSessions(sessions);
  }

  @override
  void dispose() {
    _title.dispose();
    _notes.dispose();
    _draft.close();
    super.dispose();
  }

  Future<void> _save() async {
    final l = AppLocalizations.of(context);
    final title = _title.text.trim();
    if (title.isEmpty) {
      _toast(l.programTitleRequired);
      return;
    }
    _draft.saving(true);
    final outcome = await _cubit!.save(
      id: widget.program?.id,
      title: title,
      weeks: _draft.state.weeks,
      notes: _notes.text.trim(),
      days: _draft.state.days.values.toList(),
    );
    if (!mounted) return;
    if (outcome.ok) {
      _toast(l.programSaved);
      Navigator.of(context).pop(true);
      return;
    }
    if (outcome.error != null) AppLog.warn('program_editor_screen', outcome.error!);
    _draft.saving(false);
    _toast(l.saveFailed);
  }

  Future<void> _delete() async {
    final l = AppLocalizations.of(context);
    final program = widget.program;
    if (program == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.sheet,
        title: ScriptText(l.confirmDeleteTitle,
            style: AppTypography.title.copyWith(fontSize: 16)),
        content: ScriptText(l.confirmDeleteBody,
            style: AppTypography.subtitle.copyWith(fontSize: 13)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: ScriptText(l.commonCancel,
                style: AppTypography.label
                    .copyWith(fontSize: 13, color: AppColors.textSecondary)),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: ScriptText(l.commonDelete,
                style: AppTypography.label
                    .copyWith(fontSize: 13, color: AppColors.red)),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final deleted = await programsContainer<ProgramsCubit>().delete(program.id);
    if (!mounted) return;
    if (deleted) {
      Navigator.of(context).pop(true);
      return;
    }
    _toast(l.saveFailed);
  }

  void _toast(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: ScriptText(message)));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return BlocBuilder<ProgramDraftCubit, ProgramDraftState>(
      bloc: _draft,
      builder: (context, draft) => _screen(l, draft),
    );
  }

  Widget _screen(AppLocalizations l, ProgramDraftState draft) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 6, 16, 6),
              child: Row(
                children: [
                  BackChevron(onTap: () => Navigator.of(context).maybePop()),
                  const SizedBox(width: 4),
                  Expanded(
                    child: ScriptText(
                      widget.program == null ? l.newProgram : l.editProgram,
                      style: AppTypography.screenTitleFor(
                              Directionality.of(context))
                          .copyWith(fontSize: 23),
                    ),
                  ),
                  if (widget.program != null)
                    IconButton(
                      onPressed: _delete,
                      tooltip: l.deleteProgram,
                      icon: const Icon(Icons.delete_outline,
                          size: 20, color: AppColors.textDim),
                    ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                children: [
                  CoachField(
                      key: const ValueKey<String>('program-title'),
                      label: l.programName,
                      controller: _title,
                      hint: l.programName),
                  const SizedBox(height: 14),
                  SectionCard(
                    title: l.weeksLabel,
                    child: Row(
                      children: [
                        // The increment sits on the trailing edge of the row:
                        // the right one in Arabic, the right one in English too,
                        // because the order below is resolved by direction
                        // rather than by which child is written first.
                        if (Directionality.of(context) == TextDirection.ltr)
                          _stepper(Icons.remove, _decrement),
                        if (Directionality.of(context) == TextDirection.rtl)
                          _stepper(Icons.add, _increment),
                        Expanded(
                          child: Center(
                            child: ScriptText('${draft.weeks}',
                                style: AppTypography.screenTitle.copyWith(
                                    fontSize: 30,
                                    height: 1,
                                    fontStyle: FontStyle.normal,
                                    color: AppColors.red)),
                          ),
                        ),
                        if (Directionality.of(context) == TextDirection.ltr)
                          _stepper(Icons.add, _increment),
                        if (Directionality.of(context) == TextDirection.rtl)
                          _stepper(Icons.remove, _decrement),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  SectionCard(
                    title: l.programDays,
                    child: Column(
                      children: [
                        SizedBox(
                          height: 34,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: draft.weeks,
                            separatorBuilder: (_, __) =>
                                const SizedBox(width: 6),
                            itemBuilder: (context, index) {
                              final week = index + 1;
                              final selected = week == draft.week;
                              return GestureDetector(
                                onTap: () => _draft.openWeek(week),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12),
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: selected
                                        ? AppColors.red
                                        : AppColors.surfaceDeep,
                                    borderRadius: BorderRadius.circular(9),
                                    border: Border.all(
                                      color: selected
                                          ? AppColors.red
                                          : AppColors.hairline,
                                    ),
                                  ),
                                  // Two widgets, not "أسبوع 1": a bidi isolate
                                  // around the digit swallows the space, so the
                                  // gap is a SizedBox instead of a character.
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      ScriptText(l.weekWord,
                                          style: AppTypography.caption.copyWith(
                                            fontSize: 11,
                                            color: selected
                                                ? Colors.white
                                                : AppColors.textSecondary,
                                            fontWeight: selected
                                                ? FontWeight.w700
                                                : FontWeight.w500,
                                          )),
                                      const SizedBox(width: 4),
                                      ScriptText('$week',
                                          style: AppTypography.caption.copyWith(
                                            fontSize: 11,
                                            color: selected
                                                ? Colors.white
                                                : AppColors.textSecondary,
                                            fontWeight: selected
                                                ? FontWeight.w700
                                                : FontWeight.w500,
                                          )),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                        const SizedBox(height: 12),
                        // Sunday first, the way the client app's week runs.
                        for (final weekday in _weekOrder)
                          ProgramDayRow(
                            weekday: weekday,
                            day: _draft.day(draft.week, weekday),
                            onTap: () => _pickSession(weekday),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  CoachField(
                    label: l.notesLabel,
                    controller: _notes,
                    hint: l.notesLabel,
                    maxLines: 3,
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 14),
              child: PrimaryButton(
                label: l.commonSave,
                onPressed: draft.saving ? null : _save,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _increment() => _draft.moreWeeks();

  void _decrement() => _draft.fewerWeeks();

  Widget _stepper(IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: AppColors.surfaceRaised,
          borderRadius: BorderRadius.circular(11),
          border: Border.all(color: AppColors.hairline),
        ),
        child: Icon(icon, size: 18, color: AppColors.textSecondary),
      ),
    );
  }
}
