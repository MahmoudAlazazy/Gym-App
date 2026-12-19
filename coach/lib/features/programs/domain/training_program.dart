/// One day of a program. `workoutId` is null on a rest day, which is a real
/// state the schema carries, not a missing value.
class ProgramDay {
  const ProgramDay({
    required this.weekIndex,
    required this.dayOfWeek,
    this.label,
    this.workoutId,
    this.workoutTitle,
  });

  final int weekIndex;

  /// 1 = Monday, 7 = Sunday, as the database counts.
  final int dayOfWeek;

  /// "Push", "Pull", "Rest", or whatever the coach typed.
  final String? label;
  final String? workoutId;
  final String? workoutTitle;

  bool get isRest => workoutId == null && (label == null || label!.trim().isEmpty);

  ProgramDay copyWith({String? label, String? workoutId, String? workoutTitle, bool clearWorkout = false}) {
    return ProgramDay(
      weekIndex: weekIndex,
      dayOfWeek: dayOfWeek,
      label: label ?? this.label,
      workoutId: clearWorkout ? null : (workoutId ?? this.workoutId),
      workoutTitle: clearWorkout ? null : (workoutTitle ?? this.workoutTitle),
    );
  }
}

/// A program the coach wrote: a title, a number of weeks, and a day grid.
class TrainingProgram {
  const TrainingProgram({
    required this.id,
    required this.title,
    required this.weeks,
    this.goal,
    this.notes,
    this.days = const [],
    this.assignedClients = 0,
    this.isActive = true,
    this.createdAt,
  });

  final String id;
  final String title;
  final int weeks;
  final String? goal;
  final String? notes;
  final List<ProgramDay> days;

  /// How many active assignments point at this program.
  final int assignedClients;

  /// `is_active` on the row. The database keeps no other status, so a plan is
  /// either active or it is not: there is no draft and no paused state to show.
  final bool isActive;
  final DateTime? createdAt;

  int get trainingDays => days.where((d) => !d.isRest).length;

  /// How many days of the week carry a session. Counted across the whole grid,
  /// so a four-day split is four whether it repeats for one week or twelve.
  int get daysPerWeek => {for (final day in days) if (!day.isRest) day.dayOfWeek}.length;

  /// The day for a given week and weekday, or a rest day when nothing is set.
  ProgramDay dayAt(int week, int weekday) {
    for (final day in days) {
      if (day.weekIndex == week && day.dayOfWeek == weekday) return day;
    }
    return ProgramDay(weekIndex: week, dayOfWeek: weekday);
  }
}
