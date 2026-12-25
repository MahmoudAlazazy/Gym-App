part of 'session_schedule_screen.dart';

extension _SessionScheduleScreenStateSections on _SessionScheduleScreenState {
  Widget _body(AppLocalizations l, SessionScheduleState state) {
    if (state.loading) {
      return const Center(
        child: SizedBox(
          width: 22,
          height: 22,
          child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.red),
        ),
      );
    }
    if (state.failure != null) {
      return LoadErrorState(
        title: l.loadErrorTitle,
        message: l.loadErrorBody,
        retryLabel: l.retry,
        onRetry: _cubit!.load,
      );
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      children: [
        SectionCard(
          title: l.scheduleClient,
          child: state.clients.isEmpty
              ? ScriptText(l.scheduleNoClients,
                  style: AppTypography.subtitle
                      .copyWith(fontSize: 13, color: AppColors.textDim))
              : Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final client in state.clients)
                      AppChip(
                        label: (client.fullName ?? '').isEmpty ? l.clientNoName : client.fullName!,
                        selected: client.id == state.clientId,
                        onTap: () => _cubit!.selectClient(client.id),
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
                  selected: minutes == state.minutes,
                  onTap: () => _cubit!.setMinutes(minutes),
                ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        SectionCard(
          title: l.scheduleWorkout,
          trailing: TextButton(
            onPressed: state.workouts.isEmpty ? null : _pickWorkout,
            child: ScriptText(l.scheduleChange,
                style: AppTypography.label.copyWith(fontSize: 12, color: AppColors.red)),
          ),
          child: ScheduledWorkoutRow(workout: state.workout, hasWorkouts: state.workouts.isNotEmpty),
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
                    selected: !state.online,
                    onTap: () => _cubit!.setOnline(false),
                  ),
                  AppChip(
                    label: l.scheduleOnline,
                    selected: state.online,
                    onTap: () => _cubit!.setOnline(true),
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
}
