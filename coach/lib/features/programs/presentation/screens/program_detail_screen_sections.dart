part of 'program_detail_screen.dart';

extension _ProgramDetailScreenStateSections on _ProgramDetailScreenState {
  Widget _timeline(
    AppLocalizations l,
    TrainingProgram program,
    List<CoachSession> sessions,
    ProgramWeekState view,
  ) {
    final days = [
      for (final day in program.days)
        if (day.weekIndex == view.week && !day.isRest) day,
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

    final open = view.openDayFor(days.first.dayOfWeek);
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
                _node(l, program, sessions, day, open == day.dayOfWeek, open),
                const SizedBox(height: 14),
              ],
            ],
          ),
        ],
      ),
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
}
