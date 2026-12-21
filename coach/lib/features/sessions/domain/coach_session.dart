/// One exercise inside a session. Position is the order it is shown in.
class SessionExercise {
  const SessionExercise({
    this.id,
    this.catalogueId,
    required this.name,
    this.sets = 3,
    this.reps = '10',
    this.restSeconds = 60,
    this.targetWeightKg,
    this.targetMuscle,
    this.notes,
    this.mediaPath,
  });

  /// The row this exercise already is, when it came from the server. Sent back
  /// on an edit so the save lands on the same row instead of replacing the list
  /// and losing the weight and the catalogue link with it.
  final String? id;

  /// The catalogue entry the exercise points at. The picture, the body part and
  /// the instructions on both apps come from that join.
  final String? catalogueId;

  final String name;
  final int sets;
  final String reps;
  final int restSeconds;

  /// The load the coach prescribes, in kg. Null means he did not set one, which
  /// the client reads as bodyweight or "go by feel".
  final double? targetWeightKg;
  final String? targetMuscle;
  final String? notes;

  /// The catalogue's picture for this exercise, as a path on the API
  /// (`/api/v1/uploads/...`). Null when the row points at no catalogue entry,
  /// which the screen draws as an empty tile rather than a borrowed photo.
  final String? mediaPath;

  SessionExercise copyWith({int? sets, String? reps, int? restSeconds, double? targetWeightKg}) {
    return SessionExercise(
      id: id,
      catalogueId: catalogueId,
      name: name,
      sets: sets ?? this.sets,
      reps: reps ?? this.reps,
      restSeconds: restSeconds ?? this.restSeconds,
      targetWeightKg: targetWeightKg ?? this.targetWeightKg,
      targetMuscle: targetMuscle,
      notes: notes,
      mediaPath: mediaPath,
    );
  }
}

/// A session the coach can put in a program day or assign to a client on a
/// date. It is a `workouts` row plus its `workout_exercises`.
class CoachSession {
  const CoachSession({
    required this.id,
    required this.title,
    this.description,
    this.level = 'intermediate',
    this.durationMinutes,
    this.exercises = const [],
    this.assignedThisWeek = 0,
  });

  final String id;
  final String title;
  final String? description;
  final String level;
  final int? durationMinutes;
  final List<SessionExercise> exercises;
  final int assignedThisWeek;

  int get exerciseCount => exercises.length;
  int get totalSets => exercises.fold(0, (sum, e) => sum + e.sets);
}

/// A session on a client's calendar.
class Assignment {
  const Assignment({
    required this.id,
    required this.clientId,
    required this.clientName,
    required this.title,
    this.titleAr,
    required this.scheduledFor,
    required this.status,
    this.programId,
    this.programTitle,
    this.programTitleAr,
    this.sent = false,
  });

  final String id;
  final String clientId;
  final String clientName;

  /// The session's title, which is what the client sees on his day.
  final String title;

  /// The same title in Arabic, when the server has one. A title the coach
  /// wrote himself has none, and stays exactly as he wrote it.
  final String? titleAr;

  /// The title in the language the screen is speaking.
  String titleIn(bool arabic) {
    final arabicTitle = titleAr?.trim() ?? '';
    if (!arabic) return title;
    return arabicTitle.isEmpty ? title : arabicTitle;
  }
  final DateTime scheduledFor;

  /// 'scheduled', 'in_progress', 'done' or 'skipped'.
  final String status;
  final String? programId;
  final String? programTitle;

  /// The programme's name in Arabic, when the server has one.
  final String? programTitleAr;
  final bool sent;

  bool get done => status == 'done';
  bool get skipped => status == 'skipped';
}
