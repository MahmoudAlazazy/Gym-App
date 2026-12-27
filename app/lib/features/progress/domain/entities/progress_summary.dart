/// What the progress screen shows: the work that was actually logged.
///
/// Every number here comes from `workout_logs` rows, so an empty week is empty
/// because nothing was logged, not because the read failed. The screen says
/// which of the two it is.
class ProgressSummary {
  const ProgressSummary({
    required this.sessions,
    required this.totalSets,
    required this.totalVolumeKg,
    required this.weekSets,
  });

  /// A summary with nothing in it: what the screen shows when the read has not
  /// answered yet. Never a made-up week.
  static const ProgressSummary empty = ProgressSummary(
    sessions: <ProgressSession>[],
    totalSets: 0,
    totalVolumeKg: 0,
    weekSets: <int>[0, 0, 0, 0, 0, 0, 0],
  );

  /// Newest first, capped by the read.
  final List<ProgressSession> sessions;
  final int totalSets;

  /// Sets x reps x weight, in kilograms. Bodyweight work contributes no volume,
  /// which is why it is reported next to the set count and not instead of it.
  final double totalVolumeKg;

  /// Completed sets for each of the last seven days, oldest first.
  final List<int> weekSets;

  bool get isEmpty => sessions.isEmpty;
}

class ProgressSession {
  const ProgressSession({
    required this.completedAt,
    required this.title,
    required this.sets,
    required this.volumeKg,
  });

  final DateTime completedAt;
  final String title;
  final int sets;
  final double volumeKg;
}
