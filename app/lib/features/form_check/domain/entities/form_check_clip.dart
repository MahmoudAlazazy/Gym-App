/// One clip the client sent his coach to check his form.
class FormCheckClip {
  const FormCheckClip({
    required this.exerciseName,
    required this.storagePath,
    this.id,
    this.sentAt,
    this.durationSeconds,
    this.note,
    this.watchedAt,
  });

  final String? id;
  final String exerciseName;
  final String storagePath;
  final DateTime? sentAt;

  /// How long the clip runs, when it could be read from the file itself. Null
  /// means unknown, not zero.
  final int? durationSeconds;
  final String? note;

  /// Set the moment a coach opens it. Null means he has not looked yet, which is
  /// what the coach's list shows him.
  final DateTime? watchedAt;

  bool get watched => watchedAt != null;
}

/// A clip as the coach sees it, with the client it came from.
class CoachClip {
  const CoachClip({
    required this.id,
    required this.clientId,
    required this.exerciseName,
    required this.storagePath,
    required this.recordedAt,
    this.durationSeconds,
    this.note,
    this.watchedAt,
  });

  final String id;
  final String clientId;
  final String exerciseName;
  final String storagePath;
  final DateTime recordedAt;
  final int? durationSeconds;
  final String? note;
  final DateTime? watchedAt;

  bool get watched => watchedAt != null;
}
