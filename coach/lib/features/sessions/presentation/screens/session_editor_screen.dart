import 'package:flutter/material.dart';

import '../../../../core/di/app_scope.dart';
import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/app_chip.dart';
import '../../../../core/ui/widgets/coach_field.dart';
import '../../../../core/ui/widgets/primary_button.dart';
import '../../../../core/ui/widgets/screen_header.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../../../core/ui/widgets/section_card.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../domain/coach_session.dart';
import '../../../../core/observability/app_log.dart';

/// Writes a session: its name, its level, and the exercises with their sets,
/// reps and rest. This is what a program day points at and what a client is
/// handed on his calendar.
class SessionEditorScreen extends StatefulWidget {
  const SessionEditorScreen({super.key, this.session});

  final CoachSession? session;

  @override
  State<SessionEditorScreen> createState() => _SessionEditorScreenState();
}

class _SessionEditorScreenState extends State<SessionEditorScreen> {
  final _title = TextEditingController();
  final _description = TextEditingController();
  final _minutes = TextEditingController();
  final List<SessionExercise> _exercises = [];
  String _level = 'intermediate';
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final session = widget.session;
    if (session != null) {
      _title.text = session.title;
      _description.text = session.description ?? '';
      _minutes.text = session.durationMinutes?.toString() ?? '';
      _level = session.level;
      _exercises.addAll(session.exercises);
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _minutes.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l = AppLocalizations.of(context);
    if (_title.text.trim().isEmpty) {
      _toast(l.sessionTitleRequired);
      return;
    }
    if (_exercises.isEmpty) {
      _toast(l.exerciseRequired);
      return;
    }
    setState(() => _saving = true);
    try {
      await AppScope.of(context).sessions.saveSession(
            id: widget.session?.id,
            title: _title.text.trim(),
            description: _description.text.trim(),
            level: _level,
            durationMinutes: int.tryParse(_minutes.text.trim()),
            exercises: _exercises,
          );
      if (!mounted) return;
      _toast(l.sessionSaved);
      Navigator.of(context).pop(true);
    } catch (error, stack) {
      AppLog.warn('session_editor_screen', error, stack);
      if (!mounted) return;
      setState(() => _saving = false);
      _toast(l.saveFailed);
    }
  }

  Future<void> _delete() async {
    final l = AppLocalizations.of(context);
    final session = widget.session;
    if (session == null) return;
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
      await AppScope.of(context).sessions.deleteSession(session.id);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (error, stack) {
      AppLog.warn('session_editor_screen', error, stack);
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
                      widget.session == null ? l.newSession : l.editSession,
                      style: AppTypography.screenTitleFor(
                              Directionality.of(context))
                          .copyWith(fontSize: 23),
                    ),
                  ),
                  if (widget.session != null)
                    IconButton(
                      onPressed: _delete,
                      tooltip: l.deleteSession,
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
                      key: const ValueKey<String>('session-title'),
                      label: l.sessionName,
                      controller: _title,
                      hint: l.sessionName),
                  const SizedBox(height: 14),
                  CoachField(
                    label: l.descriptionLabel,
                    controller: _description,
                    hint: l.descriptionLabel,
                    maxLines: 2,
                  ),
                  const SizedBox(height: 14),
                  CoachField(
                    label: l.minutesLabel,
                    controller: _minutes,
                    hint: '45',
                    keyboardType: TextInputType.number,
                  ),
                  const SizedBox(height: 14),
                  SectionCard(
                    title: l.level,
                    child: Wrap(
                      spacing: 8,
                      children: [
                        AppChip(
                          label: l.levelBeginner,
                          selected: _level == 'beginner',
                          onTap: () => setState(() => _level = 'beginner'),
                        ),
                        AppChip(
                          label: l.levelIntermediate,
                          selected: _level == 'intermediate',
                          onTap: () => setState(() => _level = 'intermediate'),
                        ),
                        AppChip(
                          label: l.levelAdvanced,
                          selected: _level == 'advanced',
                          onTap: () => setState(() => _level = 'advanced'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  SectionCard(
                    title: l.exercisesTitle,
                    trailing: TextButton(
                      key: const ValueKey<String>('add-exercise'),
                      onPressed: _addExercise,
                      child: ScriptText(l.addExercise,
                          style: AppTypography.label
                              .copyWith(fontSize: 12, color: AppColors.red)),
                    ),
                    child: _exercises.isEmpty
                        ? ScriptText(l.noExercisesYet,
                            style: AppTypography.subtitle.copyWith(
                                fontSize: 13, color: AppColors.textDim))
                        : Column(
                            children: [
                              for (var i = 0; i < _exercises.length; i++)
                                _exerciseRow(l, i),
                            ],
                          ),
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

  Widget _exerciseRow(AppLocalizations l, int index) {
    final exercise = _exercises[index];
    return Padding(
      padding: EdgeInsets.only(bottom: index == _exercises.length - 1 ? 0 : 8),
      child: Row(
        children: [
          Container(
            width: 26,
            height: 26,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.surfaceRaised,
              borderRadius: BorderRadius.circular(8),
            ),
            child: ScriptText('${index + 1}',
                style: AppTypography.caption.copyWith(fontSize: 11)),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ScriptText(exercise.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.label.copyWith(fontSize: 13.5)),
                const SizedBox(height: 2),
                ScriptText(
                  // The line the client will read: sets, reps, the weight on the
                  // bar, then the rest.
                  exercise.targetWeightKg == null
                      ? '${exercise.sets} × ${exercise.reps} · '
                          '${l.restSecondsShort(exercise.restSeconds)}'
                      : '${exercise.sets} × ${exercise.reps} · '
                          '${_weightLabel(exercise.targetWeightKg!)} · '
                          '${l.restSecondsShort(exercise.restSeconds)}',
                  style: AppTypography.caption.copyWith(fontSize: 10.5),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: () => _addExercise(existing: exercise, index: index),
            icon: const Icon(Icons.edit_outlined,
                size: 16, color: AppColors.textDim),
            visualDensity: VisualDensity.compact,
          ),
          IconButton(
            onPressed: () => setState(() => _exercises.removeAt(index)),
            icon: const Icon(Icons.close_rounded,
                size: 16, color: AppColors.textDim),
            visualDensity: VisualDensity.compact,
          ),
        ],
      ),
    );
  }

  /// 40 rather than 40.0, and 42.5 kept as it is: the coach writes kilos the way
  /// the gym does.
  static String _weightLabel(double kg) =>
      kg == kg.roundToDouble() ? '${kg.round()} $_kg' : '${kg.toStringAsFixed(1)} $_kg';

  static const String _kg = 'كجم';

  /// The weight the coach means, out of the field that holds it.
  ///
  /// The field is prefilled with the same label the row shows, unit and all
  /// ("42.5 كجم"), so reading it with `double.tryParse` answered null and
  /// saving an edited exercise dropped its weight without a word. The weight is
  /// the first number in the field, whether it arrived with a unit or not.
  static double? _weightFrom(String text) {
    final match = RegExp(r'\d+(?:[.,]\d+)?').firstMatch(text);
    if (match == null) return null;
    return double.tryParse(match.group(0)!.replaceAll(',', '.'));
  }

  Future<void> _addExercise({SessionExercise? existing, int? index}) async {
    final l = AppLocalizations.of(context);
    final name = TextEditingController(text: existing?.name ?? '');
    final sets = TextEditingController(text: '${existing?.sets ?? 3}');
    final reps = TextEditingController(text: existing?.reps ?? '10');
    final rest = TextEditingController(text: '${existing?.restSeconds ?? 60}');
    final weight = TextEditingController(
        text: existing?.targetWeightKg == null ? '' : _weightLabel(existing!.targetWeightKg!));

    final result = await showModalBottomSheet<SessionExercise>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.sheet,
      builder: (context) => Padding(
        padding:
            EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ScriptText(existing == null ? l.addExercise : l.exercisesTitle,
                    style:
                        AppTypography.screenTitleFor(Directionality.of(context))
                            .copyWith(fontSize: 20)),
                const SizedBox(height: 16),
                CoachField(
                    key: const ValueKey<String>('exercise-name'),
                    label: l.exerciseName,
                    controller: name,
                    hint: l.exerciseNameHint),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: CoachField(
                        key: const ValueKey<String>('exercise-sets'),
                        label: l.setsLabel,
                        controller: sets,
                        keyboardType: TextInputType.number,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: CoachField(
                          label: l.repsLabel, controller: reps, hint: '8'),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: CoachField(
                        label: l.restSeconds,
                        controller: rest,
                        keyboardType: TextInputType.number,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                CoachField(
                  key: const ValueKey<String>('exercise-weight'),
                  label: l.exerciseWeightKg,
                  controller: weight,
                  hint: '40',
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                ),
                const SizedBox(height: 18),
                PrimaryButton(
                  key: const ValueKey<String>('exercise-save'),
                  label: l.commonSave,
                  onPressed: () {
                    final exerciseName = name.text.trim();
                    if (exerciseName.isEmpty) return;
                    Navigator.of(context).pop(SessionExercise(
                      id: existing?.id,
                      catalogueId: existing?.catalogueId,
                      name: exerciseName,
                      sets: int.tryParse(sets.text.trim()) ?? 3,
                      reps: reps.text.trim().isEmpty ? '10' : reps.text.trim(),
                      restSeconds: int.tryParse(rest.text.trim()) ?? 60,
                      targetWeightKg: _weightFrom(weight.text),
                      targetMuscle: existing?.targetMuscle,
                      notes: existing?.notes,
                    ));
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );

    // The sheet's own exit animation is still running, so its fields are still
    // mounted; disposing their controllers now would leave a mounted TextField
    // listening to a disposed notifier. One frame after the sheet is gone is
    // soon enough.
    await Future<void>.delayed(const Duration(milliseconds: 400));
    name.dispose();
    sets.dispose();
    reps.dispose();
    rest.dispose();
    weight.dispose();
    if (result == null || !mounted) return;
    setState(() {
      if (index == null) {
        _exercises.add(result);
      } else {
        _exercises[index] = result;
      }
    });
  }
}
