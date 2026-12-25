import 'package:flutter/material.dart';

import '../../../../core/di/app_scope.dart';
import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/coach_field.dart';
import '../../../../core/ui/widgets/primary_button.dart';
import '../../../../core/ui/widgets/screen_header.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../../../core/ui/widgets/section_card.dart';
import '../../../../core/utils/date_labels.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../../sessions/domain/coach_session.dart';
import '../../domain/training_program.dart';
import '../../../../core/observability/app_log.dart';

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
  final Map<String, ProgramDay> _days = {};
  List<CoachSession> _sessions = const [];
  int _weeks = 4;
  int _week = 1;
  bool _saving = false;
  bool _loaded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loaded) return;
    _loaded = true;
    final program = widget.program;
    if (program != null) {
      _title.text = program.title;
      _notes.text = program.notes ?? '';
      _weeks = program.weeks;
      for (final day in program.days) {
        _days['${day.weekIndex}-${day.dayOfWeek}'] = day;
      }
    }
    _loadSessions();
  }

  Future<void> _loadSessions() async {
    try {
      final sessions = await AppScope.of(context).sessions.loadSessions();
      if (!mounted) return;
      setState(() => _sessions = sessions);
    } catch (error, stack) {
      AppLog.warn('program_editor_screen', error, stack);
      if (!mounted) return;
      setState(() => _sessions = const []);
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _notes.dispose();
    super.dispose();
  }

  ProgramDay _day(int week, int weekday) =>
      _days['$week-$weekday'] ??
      ProgramDay(weekIndex: week, dayOfWeek: weekday);

  Future<void> _save() async {
    final l = AppLocalizations.of(context);
    final title = _title.text.trim();
    if (title.isEmpty) {
      _toast(l.programTitleRequired);
      return;
    }
    setState(() => _saving = true);
    final repo = AppScope.of(context).programs;
    try {
      final String id;
      if (widget.program == null) {
        id = await repo.createProgram(
          title: title,
          weeks: _weeks,
          notes: _notes.text.trim(),
        );
      } else {
        id = widget.program!.id;
        await repo.updateProgram(
          id: id,
          title: title,
          weeks: _weeks,
          notes: _notes.text.trim(),
        );
      }
      await repo.saveDays(id, _days.values.toList());
      if (!mounted) return;
      _toast(l.programSaved);
      Navigator.of(context).pop(true);
    } catch (error, stack) {
      AppLog.warn('program_editor_screen', error, stack);
      if (!mounted) return;
      setState(() => _saving = false);
      _toast(l.saveFailed);
    }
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
    try {
      await AppScope.of(context).programs.deleteProgram(program.id);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (error, stack) {
      AppLog.warn('program_editor_screen', error, stack);
      if (!mounted) return;
      _toast(l.saveFailed);
    }
  }

  void _toast(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: ScriptText(message)));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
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
                            child: ScriptText('$_weeks',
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
                            itemCount: _weeks,
                            separatorBuilder: (_, __) =>
                                const SizedBox(width: 6),
                            itemBuilder: (context, index) {
                              final week = index + 1;
                              final selected = week == _week;
                              return GestureDetector(
                                onTap: () => setState(() => _week = week),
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
                          _dayRow(context, l, weekday),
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
                onPressed: _saving ? null : _save,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _dayRow(BuildContext context, AppLocalizations l, int weekday) {
    final day = _day(_week, weekday);
    final isRest = day.isRest;
    final label = isRest
        ? l.restDay
        : (day.label?.trim().isNotEmpty == true
            ? day.label!
            : (day.workoutTitle ?? l.restDay));
    return Padding(
      key: ValueKey<String>('day-$weekday'),
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          SizedBox(
            // Wide enough for "اتنين" and "خميس" whole; the day names are
            // words, not the three-letter stumps this used to fit.
            width: 58,
            child: ScriptText(DateLabels.weekday(l, weekday),
                style: AppTypography.label
                    .copyWith(fontSize: 12.5, color: AppColors.textSecondary)),
          ),
          Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => _pickSession(weekday),
              child: Container(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                decoration: BoxDecoration(
                  color:
                      isRest ? AppColors.surfaceDeep : const Color(0x1AE6171F),
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(
                    color:
                        isRest ? AppColors.hairline : const Color(0x55E6171F),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      isRest
                          ? Icons.bedtime_outlined
                          : Icons.fitness_center_rounded,
                      size: 14,
                      color: isRest ? AppColors.textDim : AppColors.red,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ScriptText(label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.label.copyWith(
                            fontSize: 12.5,
                            color: isRest ? AppColors.textDim : Colors.white,
                          )),
                    ),
                    const Icon(Icons.expand_more,
                        size: 16, color: AppColors.textDim),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _pickSession(int weekday) async {
    final l = AppLocalizations.of(context);
    final chosen = await showModalBottomSheet<Object>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.sheet,
      builder: (context) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
          // A coach with many sessions would otherwise overflow the sheet; the
          // list scrolls instead.
          child: SingleChildScrollView(
            child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ScriptText(l.pickSession,
                  style:
                      AppTypography.screenTitleFor(Directionality.of(context))
                          .copyWith(fontSize: 20)),
              const SizedBox(height: 14),
              if (_sessions.isEmpty)
                ScriptText(l.noSessionsToAssign,
                    style: AppTypography.subtitle
                        .copyWith(fontSize: 13, height: 1.5))
              else
                for (final session in _sessions)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    onTap: () => Navigator.of(context).pop(session),
                    leading: Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: const Color(0x1AE6171F),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.fitness_center_rounded,
                          size: 15, color: AppColors.red),
                    ),
                    title: ScriptText(session.title,
                        style: AppTypography.label.copyWith(fontSize: 14)),
                    subtitle: ScriptText(
                        '${l.exerciseCount(session.exerciseCount)} · ${l.setsCount(session.totalSets)}',
                        style: AppTypography.caption.copyWith(fontSize: 10.5)),
                  ),
              const Divider(height: 22),
              ListTile(
                contentPadding: EdgeInsets.zero,
                onTap: () => Navigator.of(context).pop('rest'),
                leading: Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceRaised,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.bedtime_outlined,
                      size: 15, color: AppColors.textDim),
                ),
                title: ScriptText(l.makeRest,
                    style: AppTypography.label.copyWith(fontSize: 14)),
              ),
            ],
          ),
          ),
        ),
      ),
    );
    if (!mounted || chosen == null) return;
    setState(() {
      if (chosen is CoachSession) {
        _days['$_week-$weekday'] = ProgramDay(
          weekIndex: _week,
          dayOfWeek: weekday,
          label: chosen.title,
          workoutId: chosen.id,
          workoutTitle: chosen.title,
        );
      } else {
        _days.remove('$_week-$weekday');
      }
    });
  }

  void _increment() {
    if (_weeks >= 52) return;
    setState(() => _weeks += 1);
  }

  void _decrement() {
    if (_weeks <= 1) return;
    setState(() {
      _weeks -= 1;
      if (_week > _weeks) _week = _weeks;
    });
  }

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
