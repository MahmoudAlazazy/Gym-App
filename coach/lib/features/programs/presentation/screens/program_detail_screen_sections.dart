part of 'program_detail_screen.dart';

extension _ProgramDetailScreenStateSections on _ProgramDetailScreenState {
  Widget _cover(AppLocalizations l, TrainingProgram program) {
    final week = _week;
    return SizedBox(
      height: 168,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(_artwork(program), fit: BoxFit.cover),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0x88050505), Color(0x44050505), Color(0xE6050505), Color(0xFF050505)],
                stops: [0, 0.35, 0.85, 1],
              ),
            ),
          ),
          Positioned(
            top: 8,
            left: 8,
            right: 8,
            child: Row(
              children: [
                BackChevron(onTap: () => Navigator.of(context).maybePop()),
                const Spacer(),
                IconButton(
                  tooltip: l.plansSortTooltip,
                  onPressed: () => _openEditor(context, program),
                  icon: const Icon(Icons.more_horiz_rounded, size: 22, color: AppColors.textPrimary),
                ),
              ],
            ),
          ),
          Positioned(
            left: 16,
            right: 16,
            bottom: 12,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    _statusPill(l, program.isActive),
                    const SizedBox(width: 8),
                    // The pill is a fixed width; the line beside it is not, and
                    // at a narrow phone it ran 39 pixels past the edge.
                    Flexible(
                      child: ScriptText(
                        '${l.plansWeeks(program.weeks)} · ${l.plansDaysPerWeek(program.daysPerWeek)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.caption.copyWith(fontSize: 10.5, color: AppColors.textSecondary),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ScriptText(
                  program.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.screenTitleUpright.copyWith(fontSize: 22, height: 1.08),
                ),
                const SizedBox(height: 6),
                ScriptText(
                  l.weekOfProgram(week, program.weeks),
                  style: AppTypography.caption.copyWith(fontSize: 11, color: AppColors.textDim),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _timeline(AppLocalizations l, TrainingProgram program, List<CoachSession> sessions) {
    final days = [
      for (final day in program.days)
        if (day.weekIndex == _week && !day.isRest) day,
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

    final open = _openDay ?? days.first.dayOfWeek;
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
                _node(l, program, sessions, day, open == day.dayOfWeek),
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

  Widget _footer(AppLocalizations l, TrainingProgram program) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
      decoration: const BoxDecoration(
        color: AppColors.background,
        border: Border(top: BorderSide(color: AppColors.hairline, width: 1)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${program.assignedClients}',
                  style: AppTypography.stat.copyWith(fontSize: 16, color: AppColors.textPrimary),
                ),
                const SizedBox(height: 3),
                ScriptText(
                  l.plansAssignedTo(program.assignedClients),
                  maxLines: 2,
                  style: AppTypography.caption.copyWith(fontSize: 9.5, color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
          // The two buttons and the count share one row. At a narrow phone the
          // labels ran 63 pixels past the edge, so each button can shrink and
          // its label scales down instead of overflowing.
          Flexible(
            child: GestureDetector(
              onTap: () => AssignSheet.show(context),
              child: Container(
                height: 40,
                padding: const EdgeInsets.symmetric(horizontal: 15),
                decoration:
                    BoxDecoration(color: AppColors.red, borderRadius: BorderRadius.circular(12)),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.add_rounded, size: 16, color: Colors.white),
                    const SizedBox(width: 6),
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          l.programAssignClient,
                          style: AppTypography.label.copyWith(fontSize: 11.5, color: Colors.white),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 9),
          Flexible(
            child: GestureDetector(
              onTap: () => _openEditor(context, program),
              child: Container(
                height: 40,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  color: AppColors.surfaceAlt,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.hairlineStrong),
                ),
                child: Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      l.programEdit,
                      style: AppTypography.label.copyWith(fontSize: 11.5, color: AppColors.textPrimary),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
