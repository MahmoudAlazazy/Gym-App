import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../di/programs_module.dart';
import '../../../../core/error/coach_error_text.dart';
import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/coach_field.dart';
import '../../../../core/ui/widgets/primary_button.dart';
import '../../../../core/ui/widgets/screen_header.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../../catalogue/data/catalogue_repository.dart';
import '../../../catalogue/domain/catalogue_exercise.dart';
import '../../domain/program_draft.dart';
import '../../domain/program_saver.dart';
import '../widgets/catalogue_picker.dart';
import '../new_program_cubit.dart';
import '../widgets/new_program_day_card.dart';

part 'new_program_screen_sections.dart';

/// Writes a program on one page: what it is called, how long it runs, and the
/// days it is made of, each carrying the exercises the coach picked out of the
/// catalogue.
///
/// The exercises come from the API's catalogue with its own pictures. Saving
/// goes to the API in the order the data needs: the program first, then one
/// session per day, then the day grid that points each day at its session. A
/// step that fails leaves the earlier ones saved and says so, rather than
/// reporting a save that did not happen.
class NewProgramScreen extends StatefulWidget {
  const NewProgramScreen({super.key});

  @override
  State<NewProgramScreen> createState() => _NewProgramScreenState();
}

class _NewProgramScreenState extends State<NewProgramScreen> {
  final _title = TextEditingController();
  final _notes = TextEditingController();
  /// What is being written. The rules about what a complete programme is, and
  /// the order it is stored in, live in the draft and the saver; the screen
  /// keeps the controllers, the spinner and the sheets.
  late final NewProgramCubit _cubit = NewProgramCubit();
  CatalogueRepository? _catalogue;
  bool _wired = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_wired) return;
    _wired = true;
    _catalogue = catalogueOrNull();
  }

  @override
  void dispose() {
    _title.dispose();
    _notes.dispose();
    _cubit.close();
    super.dispose();
  }

  Future<void> _pickExercises(int dayIndex) async {
    final catalogue = _catalogue;
    if (catalogue == null) {
      _cubit.catalogueMissing();
      return;
    }
    final picked = await showModalBottomSheet<List<CatalogueExercise>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      builder: (_) => CataloguePicker(repository: catalogue),
    );
    if (picked == null || picked.isEmpty || !mounted) return;
    _cubit.addExercises(dayIndex, picked);
  }

  Future<void> _save() async {
    final l = AppLocalizations.of(context);
    final result = await _cubit.save(
      saver: programsContainer<ProgramSaver>(),
      title: _title.text,
      notes: _notes.text,
      dayLabel: (index) => l.newProgramDay(index + 1),
    );
    if (!mounted) return;
    if (result == ProgramSaveResult.saved) Navigator.of(context).pop(true);
  }

  /// The sentence under the save button. The problem is the cubit's; the words
  /// are the screen's, because they are language.
  String? _problemText(AppLocalizations l, NewProgramState state) {
    final problem = state.problem;
    if (problem == null) return null;
    return switch (problem) {
      NewProgramProblem.catalogueNeedsServer => l.newProgramCatalogueNeedsServer,
      NewProgramProblem.needsName => l.newProgramNeedName,
      NewProgramProblem.needsExercise => l.newProgramNeedExercise,
      NewProgramProblem.saveFailed => l.newProgramSaveFailed(coachErrorText(l, state.error)),
      NewProgramProblem.daysNotSaved => l.newProgramDaysNotSaved(coachErrorText(l, state.error)),
    };
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return BlocProvider<NewProgramCubit>.value(
      value: _cubit,
      child: BlocBuilder<NewProgramCubit, NewProgramState>(
        builder: (context, state) => _scaffold(context, l, state),
      ),
    );
  }

  Widget _scaffold(BuildContext context, AppLocalizations l, NewProgramState state) {
    final draft = state.draft;
    final added = draft.addedDayCount;
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 6, 16, 0),
              child: Row(
                children: [
                  BackChevron(onTap: () => Navigator.of(context).maybePop()),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(l.newProgramTitle,
                        style: AppTypography.title.copyWith(fontSize: 20)),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 18),
                children: [
                  CoachField(
                      label: l.newProgramName,
                      hint: l.newProgramNameHint,
                      controller: _title),
                  const SizedBox(height: 12),
                  CoachField(
                    label: l.newProgramDescription,
                    hint: l.newProgramDescriptionHint,
                    controller: _notes,
                    maxLines: 2,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: _Stepper(
                          label: l.newProgramWeeks,
                          value: '${draft.weeks}',
                          onMinus: draft.weeks > 1
                              ? () => _cubit.setWeeks(draft.weeks - 1)
                              : null,
                          onPlus: draft.weeks < 52
                              ? () => _cubit.setWeeks(draft.weeks + 1)
                              : null,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _Stepper(
                          label: l.newProgramDaysPerWeek,
                          value: '${draft.days.length}',
                          onMinus: draft.days.length > 1
                              ? () => _cubit.setDayCount(draft.days.length - 1)
                              : null,
                          onPlus: draft.days.length < 7
                              ? () => _cubit.setDayCount(draft.days.length + 1)
                              : null,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Container(width: 3, height: 13, color: AppColors.red),
                      const SizedBox(width: 7),
                      Text(l.newProgramDays,
                          style: AppTypography.sectionTitle
                              .copyWith(fontSize: 13)),
                      const SizedBox(width: 7),
                      Text(
                        l.newProgramDaysAdded(added, draft.days.length),
                        style: AppTypography.caption
                            .copyWith(fontSize: 10, color: AppColors.textDim),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  for (var i = 0; i < draft.days.length; i++) ...[
                    if (i > 0) const SizedBox(height: 9),
                    NewProgramDayCard(
                      index: i,
                      day: draft.days[i],
                      onRename: (value) => draft.days[i].name = value,
                      onEditExercise: (e) => _editExercise(draft.days[i], e),
                      onRemoveExercise: (e) => _cubit.removeExercise(i, e),
                      onPickExercises: () => _pickExercises(i),
                    ),
                  ],
                  const SizedBox(height: 9),
                  GestureDetector(
                    onTap: draft.days.length < 7
                        ? () => _cubit.setDayCount(draft.days.length + 1)
                        : null,
                    behavior: HitTestBehavior.opaque,
                    child: Container(
                      height: 46,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0x33FFFFFF)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.add_rounded,
                              size: 16, color: AppColors.textMuted),
                          const SizedBox(width: 5),
                          Text(l.newProgramAddDay,
                              style: AppTypography.caption
                                  .copyWith(fontSize: 11.5)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
              decoration: const BoxDecoration(
                color: AppColors.surface,
                border: Border(top: BorderSide(color: AppColors.hairline)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Above the button, not at the end of the form: a save that
                  // refuses has to say why where the thumb already is.
                  if (_problemText(l, state) != null) ...[
                    ScriptText(
                      _problemText(l, state)!,
                      textAlign: TextAlign.center,
                      style: AppTypography.caption.copyWith(
                          fontSize: 11.5, color: const Color(0xFFFF8A8F)),
                    ),
                    const SizedBox(height: 8),
                  ],
                  PrimaryButton(
                label: l.newProgramSave,
                height: 50,
                onPressed: state.saving ? null : _save,
                icon: state.saving
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white),
                      )
                    : null,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _exerciseChip(DayDraft day, int index) {
    final draft = day.exercises[index];
    return GestureDetector(
      onTap: () => _editExercise(day, index),
      onLongPress: () => setState(() => day.exercises.removeAt(index)),
      behavior: HitTestBehavior.opaque,
      child: CatalogueThumb(path: draft.exercise.mediaPath, size: 40),
    );
  }

}

/// A number with a minus and a plus. Used for weeks, days and the sets of an
/// exercise, so the three read the same way.
class _Stepper extends StatelessWidget {
  const _Stepper(
      {required this.label, required this.value, this.onMinus, this.onPlus});

  final String label;
  final String value;
  final VoidCallback? onMinus;
  final VoidCallback? onPlus;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: AppTypography.caption
                .copyWith(fontSize: 9.5, color: AppColors.textDim)),
        const SizedBox(height: 6),
        Container(
          height: 42,
          padding: const EdgeInsets.symmetric(horizontal: 6),
          decoration: BoxDecoration(
            color: const Color(0xFF151515),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0x17FFFFFF)),
          ),
          child: Row(
            children: [
              _step(Icons.remove_rounded, onMinus),
              Expanded(
                child: Center(
                  child: Text(value,
                      style: AppTypography.title.copyWith(fontSize: 14)),
                ),
              ),
              _step(Icons.add_rounded, onPlus),
            ],
          ),
        ),
      ],
    );
  }

  Widget _step(IconData icon, VoidCallback? onTap) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: 26,
        height: 34,
        child: Icon(icon,
            size: 15,
            color: onTap == null ? AppColors.textDim : AppColors.textPrimary),
      ),
    );
  }
}
