part of 'program_editor_screen.dart';

extension _ProgramEditorScreenStateSections on _ProgramEditorScreenState {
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
}
