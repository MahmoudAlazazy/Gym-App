/// One exercise inside a workout the coach is authoring.
class WorkoutItemDraft {
  const WorkoutItemDraft({
    required this.catalogueId,
    required this.name,
    this.sets = 3,
    this.reps = '10',
    this.restSeconds = 60,
    this.notes,
  });

  final String catalogueId;
  final String name;
  final int sets;
  final String reps;
  final int restSeconds;
  final String? notes;
}

/// What the coach saves. The coach authors it; the client never writes here.
class WorkoutDraft {
  const WorkoutDraft({
    required this.title,
    required this.items,
    this.level = 'intermediate',
    this.durationMinutes,
  });

  final String title;
  final List<WorkoutItemDraft> items;
  final String level;
  final int? durationMinutes;
}

/// One day of a weekly program: a workout or a rest day.
class ProgramDayDraft {
  const ProgramDayDraft({
    required this.dayOfWeek,
    this.workoutId,
    this.label,
    this.weekIndex = 1,
  });

  final int dayOfWeek; // 1 = Monday
  final String? workoutId; // null = rest
  final String? label;
  final int weekIndex;
}

class ProgramDraft {
  const ProgramDraft({
    required this.title,
    required this.weeks,
    required this.days,
    this.goal,
    this.notes,
  });

  final String title;
  final int weeks;
  final List<ProgramDayDraft> days;
  final String? goal;
  final String? notes;
}
