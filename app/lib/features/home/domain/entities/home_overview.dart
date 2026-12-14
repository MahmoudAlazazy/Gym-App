/// Everything the home screen shows, in one value.
class HomeOverview {
  const HomeOverview({
    this.firstName,
    this.avatarUrl,
    this.coach,
    this.today,
    required this.progress,
  });

  /// The client's first name, or null when the profile has none yet.
  final String? firstName;

  /// His own photo, or null when he has not set one. The header draws his
  /// initial in that case rather than a stranger's face.
  final String? avatarUrl;

  /// The coach he is subscribed to, or null when he has none.
  final CoachSummary? coach;

  /// Today's session, or null on a rest day.
  final TodayWorkout? today;

  final WeeklyProgress progress;
}

class CoachSummary {
  const CoachSummary({required this.id, this.name, this.headline, this.avatarUrl});

  final String id;
  final String? name;
  final String? headline;

  /// The coach's photo from his profile. Null until he sets one.
  final String? avatarUrl;
}

class TodayWorkout {
  const TodayWorkout({
    required this.assignmentId,
    required this.workoutId,
    required this.title,
    this.level,
    this.durationMinutes,
    this.exerciseCount = 0,
  });

  final String assignmentId;
  final String workoutId;
  final String title;
  final String? level;
  final int? durationMinutes;
  final int exerciseCount;
}

/// The week so far.
class WeeklyProgress {
  const WeeklyProgress({
    required this.completedDays,
    this.targetDays,
    this.streakDays = 0,
    this.caloriesKcal,
  });

  /// Days this week with at least one logged set.
  final int completedDays;

  /// The client's own days-per-week answer. Null when he never answered, so the
  /// screen shows the count instead of a percentage of an invented target.
  final int? targetDays;

  final int streakDays;

  /// Active energy for the same period the ring covers, worked out from the
  /// logged sets (see energy_estimate.dart). Null when nothing was logged, or
  /// when a session has no usable window: the tile then says it is not tracked
  /// rather than showing a made-up number.
  final int? caloriesKcal;


  /// Null when there is no target to divide by.
  double? get fraction {
    final target = targetDays;
    if (target == null || target <= 0) return null;
    final value = completedDays / target;
    return value > 1 ? 1 : value;
  }
}
