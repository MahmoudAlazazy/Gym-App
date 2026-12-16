/// Everything the home screen shows, in one value.
class HomeOverview {
  const HomeOverview({
    this.firstName,
    this.avatarUrl,
    this.coach,
    this.today,
    this.weekWorkouts = const [],
    this.upcomingSessions = const [],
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

  /// This week's assignments, in date order. Empty when the coach scheduled
  /// nothing, and then the dots are left out.
  final List<WeekWorkout> weekWorkouts;

  /// The coaching sessions he has coming: real bookings, not a reminder the app
  /// invented.
  final List<UpcomingSession> upcomingSessions;

  final WeeklyProgress progress;
}

class CoachSummary {
  const CoachSummary(
      {required this.id, this.name, this.headline, this.avatarUrl});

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
    this.exercises = const [],
    this.focus = const [],
  });

  final String assignmentId;
  final String workoutId;
  final String title;
  final String? level;
  final int? durationMinutes;
  final int exerciseCount;

  /// The session the coach built, in his order. Empty when he has not filled it
  /// yet, which the screen says rather than padding out.
  final List<WorkoutExercise> exercises;

  /// The muscles this session trains, taken from its exercises. Empty when the
  /// exercises carry none, and then the line is left out.
  final List<String> focus;
}

/// One row of the session: what to do, how many sets, how many reps.
class WorkoutExercise {
  const WorkoutExercise({
    required this.name,
    required this.sets,
    required this.reps,
    this.targetMuscle,
    this.nameAr,
    this.id,
    this.mediaUrl,
    this.clipUrl,
  });

  final String name;

  /// The catalogue's Arabic name for the same movement. Null when the coach
  /// wrote his own exercise and it is not linked to the catalogue, and then the
  /// screen shows his words rather than a translation of them.
  final String? nameAr;

  /// The row's own id in the session, so the exercise page can write to it.
  final String? id;

  /// The catalogue's picture and clip for this movement. Null when the exercise
  /// is the coach's own and is not linked to the catalogue.
  final String? mediaUrl;
  final String? clipUrl;
  final int sets;
  final String reps;
  final String? targetMuscle;
}

/// One assignment in the current week: enough for the dots under the hero to
/// count the week and point at today.
class WeekWorkout {
  const WeekWorkout({required this.date, required this.status, this.title});

  final DateTime date;
  final String status;
  final String? title;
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

/// One booked coaching session: when it starts and what it is called.
class UpcomingSession {
  const UpcomingSession({required this.title, required this.startsAt});

  final String title;
  final DateTime startsAt;
}
