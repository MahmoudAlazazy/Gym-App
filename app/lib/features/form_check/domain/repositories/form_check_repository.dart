import '../../../../core/services/document_picker.dart';
import '../entities/form_check_clip.dart';

/// Sending a form-check clip to the coach, and the coach reading it.
///
/// Upload and row are separate on purpose: a retry after a failed row insert
/// reuses the file already in the bucket instead of uploading it twice, so one
/// clip can never become two rows.
abstract interface class FormCheckRepository {
  /// The bucket the clips live in is not on the server yet.
  static const String missingBucket = 'clips_bucket_missing';

  /// This client has no coach, so there is nobody to send a clip to.
  static const String noCoach = 'no_coach';

  /// Whether a coach is linked to this client. The screen asks once so it can
  /// offer the on-device check instead of a send that would be refused.
  Future<bool> hasCoach();

  /// Stores the file in the private clips bucket and returns its path.
  Future<String> uploadClip(PickedDocument clip);

  /// Writes the row that points at that path.
  Future<FormCheckClip> saveClip({
    required String storagePath,
    required String exerciseName,
    int? durationSeconds,
    String? note,
  });

  /// A client's clips for his coach, newest first.
  Future<List<CoachClip>> clipsForClient(String clientId);

  /// A short-lived signed URL. Never a public link: the bucket is private.
  Future<String> signedUrl(String storagePath);

  /// Records that the coach opened it.
  Future<void> markWatched(String clipId);
}
