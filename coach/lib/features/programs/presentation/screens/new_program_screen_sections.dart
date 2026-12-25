part of 'new_program_screen.dart';

extension _NewProgramScreenStateSections on _NewProgramScreenState {
  Future<void> _editExercise(DayDraft day, int index) async {
    final l = AppLocalizations.of(context);
    final draft = day.exercises[index];
    var sets = draft.sets;
    var reps = draft.reps;
    var rest = draft.rest;
    final repsController = TextEditingController(text: draft.reps);
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: ScriptText(draft.exercise.name,
            style: AppTypography.title.copyWith(fontSize: 15)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: _Stepper(
                    label: l.newProgramSets,
                    value: '$sets',
                    onMinus: sets > 1 ? () => sets -= 1 : null,
                    onPlus: sets < 20 ? () => sets += 1 : null,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _Stepper(
                    label: l.newProgramRest,
                    value: '$rest',
                    onMinus: rest >= 15 ? () => rest -= 15 : null,
                    onPlus: rest < 600 ? () => rest += 15 : null,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: repsController,
              onChanged: (value) => reps = value,
              style: AppTypography.caption.copyWith(fontSize: 12),
              decoration:
                  InputDecoration(labelText: l.newProgramReps, isDense: true),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: ScriptText(l.newProgramRemove,
                style: AppTypography.caption
                    .copyWith(fontSize: 12, color: AppColors.red)),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: ScriptText(l.newProgramDone,
                style: AppTypography.caption.copyWith(fontSize: 12)),
          ),
        ],
      ),
    );
    if (saved == null) return;
    if (!saved) {
      setState(() => day.exercises.removeAt(index));
      return;
    }
    setState(() {
      draft.sets = sets;
      draft.reps = reps.trim().isEmpty ? draft.reps : reps.trim();
      draft.rest = rest;
    });
  }
}
