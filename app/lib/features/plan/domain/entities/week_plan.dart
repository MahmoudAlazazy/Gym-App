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

  /// Nothing at all this week: no coach plan and nothing of his own. The screen
  /// offers him the builder instead of a blank week.
  bool get isEmpty => sessions.isEmpty;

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
    this.titleAr,
    this.labelAr,
    this.durationMinutes,
    this.exerciseCount = 0,
    this.done = false,
    this.assignmentId,
    this.mine = false,
    this.muscles = const [],
    this.firstStillUrl,
  });

  final DateTime date;

  /// 1 = Monday, as the program stores it.
  final int dayOfWeek;

  /// The coach's label for the day ("Push", "Rest"), when he set one.
  final String? label;

  /// The same two, in Arabic, when the server has them. A session whose coach
  /// wrote his own name keeps it: nothing here invents a translation.
  final String? titleAr;
  final String? labelAr;

  /// The session's name in the language the screen is speaking.
  String? titleIn(bool arabic) => arabic ? (titleAr ?? title) : title;
  String? labelIn(bool arabic) => arabic ? (labelAr ?? label) : label;

  /// Null on a rest day.
  final String? workoutId;
  final String? title;
  final int? durationMinutes;
  final int exerciseCount;

  /// True when the assignment for this workout on this day is done.
  final bool done;

  /// The assignment this session opens. Without it the row is a label, not a
  /// session he can train.
  final String? assignmentId;

  /// True for a workout he built himself rather than one the coach sent.
  final bool mine;

  /// The muscles the session's exercises train, in the order they appear and
  /// without repeats. Empty when the session carries no exercises to read.
  final List<String> muscles;

  /// The still of the session's first movement, from the catalogue. Null when
  /// the day has no movement or its catalogue row has no picture.
  final String? firstStillUrl;

  bool get isRestDay => workoutId == null;

  /// True when there is anything to say about the session beyond its title.
  /// The words themselves belong to the language, so the screen writes them.
  bool get hasDetails =>
      durationMinutes != null || exerciseCount > 0 || muscles.isNotEmpty;
}
