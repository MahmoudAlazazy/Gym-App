import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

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
  final ProgramDraft _draft = ProgramDraft();
  bool _saving = false;
  String? _error;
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
    super.dispose();
  }

  void _setDayCount(int count) {
    setState(() => _draft.setDayCount(count));
  }

  Future<void> _pickExercises(int dayIndex) async {
    final catalogue = _catalogue;
    final l = AppLocalizations.of(context);
    if (catalogue == null) {
      setState(() => _error = l.newProgramCatalogueNeedsServer);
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
    setState(() => _draft.addExercises(dayIndex, picked));
  }

  Future<void> _save() async {
    final l = AppLocalizations.of(context);
    _draft.title = _title.text;
    _draft.notes = _notes.text;
    final problem = _draft.problem;
    if (problem != null) {
      setState(() => _error = switch (problem) {
            ProgramDraftProblem.needsName => l.newProgramNeedName,
            ProgramDraftProblem.needsExercise => l.newProgramNeedExercise,
          });
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final outcome = await programsContainer<ProgramSaver>()
        .save(_draft, dayLabel: (index) => l.newProgramDay(index + 1));
    if (!mounted) return;
    switch (outcome.result) {
      case ProgramSaveResult.saved:
        Navigator.of(context).pop(true);
      case ProgramSaveResult.notStarted:
        setState(() {
          _saving = false;
          _error = l.newProgramSaveFailed(coachErrorText(l, outcome.error));
        });
      case ProgramSaveResult.partlySaved:
        setState(() {
          _saving = false;
          _error = l.newProgramDaysNotSaved(coachErrorText(l, outcome.error));
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final added = _draft.addedDayCount;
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
                          value: '${_draft.weeks}',
                          onMinus: _draft.weeks > 1
                              ? () => setState(() => _draft.weeks -= 1)
                              : null,
                          onPlus: _draft.weeks < 52
                              ? () => setState(() => _draft.weeks += 1)
                              : null,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _Stepper(
                          label: l.newProgramDaysPerWeek,
                          value: '${_draft.days.length}',
                          onMinus: _draft.days.length > 1
                              ? () => _setDayCount(_draft.days.length - 1)
                              : null,
                          onPlus: _draft.days.length < 7
                              ? () => _setDayCount(_draft.days.length + 1)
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
                        l.newProgramDaysAdded(added, _draft.days.length),
                        style: AppTypography.caption
                            .copyWith(fontSize: 10, color: AppColors.textDim),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  for (var i = 0; i < _draft.days.length; i++) ...[
                    if (i > 0) const SizedBox(height: 9),
                    NewProgramDayCard(
                      index: i,
                      day: _draft.days[i],
                      onRename: (value) => _draft.days[i].name = value,
                      onEditExercise: (e) => _editExercise(_draft.days[i], e),
                      onRemoveExercise: (e) => setState(
                          () => _draft.days[i].exercises.removeAt(e)),
                      onPickExercises: () => _pickExercises(i),
                    ),
                  ],
                  const SizedBox(height: 9),
                  GestureDetector(
                    onTap: _draft.days.length < 7
                        ? () => _setDayCount(_draft.days.length + 1)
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
                  if (_error != null) ...[
                    ScriptText(
                      _error!,
                      textAlign: TextAlign.center,
                      style: AppTypography.caption.copyWith(
                          fontSize: 11.5, color: const Color(0xFFFF8A8F)),
                    ),
                    const SizedBox(height: 8),
                  ],
                  PrimaryButton(
                label: l.newProgramSave,
                height: 50,
                onPressed: _saving ? null : _save,
                icon: _saving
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
