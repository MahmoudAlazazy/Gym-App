/// The week the coach gave this client, as the plan screen shows it.
class WeekPlan {
  const WeekPlan({
    required this.weekIndex,
    required this.weeks,
    required this.sessions,
    this.coachName,
    this.programTitle,
  });

  /// 1-based week of the program, clamped to [weeks].
  final int weekIndex;
  final int weeks;
  final List<PlanSession> sessions;
  final String? coachName;
  final String? programTitle;

  bool get isLastWeek => weekIndex >= weeks;

  /// The sessions on one calendar day, in program order.
  List<PlanSession> on(DateTime day) {
    final target = DateTime(day.year, day.month, day.day);
    return sessions.where((s) => s.date == target).toList(growable: false);
  }

  /// The first session that is not done yet, which the screen highlights.
  PlanSession? get nextUp {
    for (final session in sessions) {
      if (!session.done && session.workoutId != null) return session;
    }
    return null;
  }
}

class PlanSession {
  const PlanSession({
    required this.date,
    required this.dayOfWeek,
    this.label,
    this.workoutId,
    this.title,
    this.durationMinutes,
    this.exerciseCount = 0,
    this.done = false,
  });

  final DateTime date;

  /// 1 = Monday, as the program stores it.
  final int dayOfWeek;

  /// The coach's label for the day ("Push", "Rest"), when he set one.
  final String? label;

  /// Null on a rest day.
  final String? workoutId;
  final String? title;
  final int? durationMinutes;
  final int exerciseCount;

  /// True when the assignment for this workout on this day is done.
  final bool done;

  bool get isRestDay => workoutId == null;

  /// "45 min • 4 exercises", built from what is actually known: a part with no
  /// data is left out rather than shown as a zero.
  String? get summary {
    final parts = <String>[
      if (durationMinutes != null) '$durationMinutes min',
      if (exerciseCount > 0) '$exerciseCount exercises',
    ];
    return parts.isEmpty ? null : parts.join(' • ');
  }
}
