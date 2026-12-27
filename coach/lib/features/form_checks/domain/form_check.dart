/// One clip a client filmed of a set, sent to his coach to look at.
///
/// It is the coach's copy of the same row the client app writes: the client
/// films it, the coach watches it and answers, and the answer goes back to the
/// client. Nothing here is derived from another screen, so a clip that arrives
/// while the app is open shows up on the next read.
class FormCheck {
  const FormCheck({
    required this.id,
    required this.clientId,
    required this.clientName,
    this.exercise,
    this.videoUrl,
    this.note,
    this.status = 'pending',
    this.reply,
    this.repliedAt,
    this.createdAt,
    this.durationSeconds,
    this.watchedAt,
  });

  final String id;
  final String clientId;

  /// The client's name as the roster knows it, so the list reads without a
  /// second lookup.
  final String clientName;
  final String? exercise;
  final String? videoUrl;

  /// What the client asked the coach to look at.
  final String? note;
  final String status;
  final String? reply;
  final DateTime? repliedAt;
  final DateTime? createdAt;
  final int? durationSeconds;

  /// When the coach opened it. Set once, never cleared.
  final DateTime? watchedAt;

  bool get isAnswered => status == 'reviewed' || (reply != null && reply!.trim().isNotEmpty);
  bool get isWatched => watchedAt != null;

  /// The length as mm:ss, or null when the phone that recorded it did not say.
  String? get durationLabel {
    final seconds = durationSeconds;
    if (seconds == null || seconds <= 0) return null;
    final minutes = seconds ~/ 60;
    final rest = seconds % 60;
    return '$minutes:${rest.toString().padLeft(2, '0')}';
  }
}
