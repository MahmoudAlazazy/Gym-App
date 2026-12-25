part of 'session_schedule_screen.dart';

extension _SessionScheduleScreenStateSections on _SessionScheduleScreenState {
  Widget _body(AppLocalizations l) {
    if (_loading) {
      return const Center(
        child: SizedBox(
          width: 22,
          height: 22,
          child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.red),
        ),
      );
    }
    if (_failure != null) {
      return LoadErrorState(
        title: l.loadErrorTitle,
        message: l.loadErrorBody,
        retryLabel: l.retry,
        onRetry: _load,
      );
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      children: [
        SectionCard(
          title: l.scheduleClient,
          child: _clients.isEmpty
              ? ScriptText(l.scheduleNoClients,
                  style: AppTypography.subtitle
                      .copyWith(fontSize: 13, color: AppColors.textDim))
              : Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final client in _clients)
                      AppChip(
                        label: (client.fullName ?? '').isEmpty ? l.clientNoName : client.fullName!,
                        selected: client.id == _clientId,
                        onTap: () => setState(() => _clientId = client.id),
                      ),
                  ],
                ),
        ),
        const SizedBox(height: 14),
        SectionCard(
          title: l.scheduleWhen,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(child: _field(l.scheduleDate, _dateText, Icons.calendar_today_outlined, _pickDate)),
                  const SizedBox(width: 12),
                  Expanded(child: _field(l.scheduleTime, _timeText, Icons.schedule, _pickTime)),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Icon(Icons.info_outline, size: 14, color: AppColors.textDim),
                  const SizedBox(width: 6),
                  Expanded(
                    child: ScriptText(
                      l.scheduleNote,
                      style: AppTypography.caption
                          .copyWith(fontSize: 10.5, color: AppColors.textDim),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        SectionCard(
          title: l.scheduleDuration,
          child: Wrap(
            spacing: 8,
            children: [
              for (final minutes in const [45, 60, 90])
                AppChip(
                  label: l.durationChip(minutes),
                  selected: minutes == _minutes,
                  onTap: () => setState(() => _minutes = minutes),
                ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        SectionCard(
          title: l.scheduleWorkout,
          trailing: TextButton(
            onPressed: _workouts.isEmpty ? null : _pickWorkout,
            child: ScriptText(l.scheduleChange,
                style: AppTypography.label.copyWith(fontSize: 12, color: AppColors.red)),
          ),
          child: _workoutRow(l),
        ),
        const SizedBox(height: 14),
        SectionCard(
          title: l.schedulePlace,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                children: [
                  AppChip(
                    label: l.scheduleAtGym,
                    selected: !_online,
                    onTap: () => setState(() => _online = false),
                  ),
                  AppChip(
                    label: l.scheduleOnline,
                    selected: _online,
                    onTap: () => setState(() => _online = true),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              CoachField(
                label: l.notesLabel,
                controller: _notes,
                hint: l.notesHint,
                maxLines: 2,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _workoutRow(AppLocalizations l) {
    final workout = _workout;
    return Row(
      children: [
        Container(
          width: 34,
          height: 34,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: AppColors.surfaceRaised,
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Icon(Icons.fitness_center, size: 17, color: AppColors.red),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ScriptText(
                workout?.title ?? (_workouts.isEmpty ? l.scheduleNoWorkouts : l.schedulePickWorkout),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.label.copyWith(
                  fontSize: 13.5,
                  color: workout == null ? AppColors.textDim : AppColors.textPrimary,
                ),
              ),
              if (workout != null) ...[
                const SizedBox(height: 2),
                ScriptText(
                  l.exerciseCount(workout.exerciseCount),
                  style: AppTypography.caption.copyWith(fontSize: 10.5),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
