part of 'new_program_screen.dart';

extension _NewProgramScreenStateSections on _NewProgramScreenState {
  Widget _dayCard(AppLocalizations l, int index) {
    final day = _draft.days[index];
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 11, 12, 12),
      decoration: BoxDecoration(
        color: const Color(0xFF111111),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0x17FFFFFF)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(l.newProgramDay(index + 1),
                  style: AppTypography.title.copyWith(fontSize: 12.5)),
              const SizedBox(width: 8),
              Expanded(
                child: TextFormField(
                  initialValue: day.name,
                  onChanged: (value) => day.name = value,
                  textInputAction: TextInputAction.next,
                  style: AppTypography.caption
                      .copyWith(fontSize: 11.5, color: AppColors.textSecondary),
                  decoration: InputDecoration(
                    isDense: true,
                    hintText: l.newProgramDayNameHint,
                    hintStyle: AppTypography.caption
                        .copyWith(fontSize: 11.5, color: AppColors.textDim),
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: day.exercises.isEmpty
                      ? const Color(0xFF181818)
                      : const Color(0x22E6171F),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: day.exercises.isEmpty
                        ? const Color(0x1FFFFFFF)
                        : const Color(0x4DE6171F),
                  ),
                ),
                child: Text(
                  l.programExercisesCount(day.exercises.length),
                  style: AppTypography.caption.copyWith(
                    fontSize: 9,
                    color: day.exercises.isEmpty
                        ? AppColors.textMuted
                        : const Color(0xFFFF5A60),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              for (var e = 0; e < day.exercises.length; e++)
                _exerciseChip(day, e),
              GestureDetector(
                onTap: () => _pickExercises(index),
                behavior: HitTestBehavior.opaque,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(9),
                        border: Border.all(color: const Color(0x33FFFFFF)),
                      ),
                      child: const Icon(Icons.add_rounded,
                          size: 14, color: AppColors.textMuted),
                    ),
                    const SizedBox(width: 6),
                    Text(l.newProgramAddExercise,
                        style: AppTypography.caption
                            .copyWith(fontSize: 9.5, color: AppColors.textDim)),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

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
