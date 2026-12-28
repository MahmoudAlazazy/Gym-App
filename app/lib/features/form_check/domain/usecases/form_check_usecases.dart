import '../../../../core/services/document_picker.dart';
import '../entities/form_check_clip.dart';
import '../repositories/form_check_repository.dart';

class LoadCoachPresence {
  const LoadCoachPresence(this._repository);

  final FormCheckRepository _repository;

  /// True when a coach is linked to the signed-in client.
  Future<bool> call() => _repository.hasCoach();
}

class UploadFormCheckClip {
  const UploadFormCheckClip(this._repository);

  final FormCheckRepository _repository;

  Future<String> call(PickedDocument clip) => _repository.uploadClip(clip);
}

class SaveFormCheckClip {
  const SaveFormCheckClip(this._repository);

  final FormCheckRepository _repository;

  Future<FormCheckClip> call({
    required String storagePath,
    required String exerciseName,
    int? durationSeconds,
    String? note,
  }) =>
      _repository.saveClip(
        storagePath: storagePath,
        exerciseName: exerciseName,
        durationSeconds: durationSeconds,
        note: note,
      );
}

class LoadClientClips {
  const LoadClientClips(this._repository);

  final FormCheckRepository _repository;

  Future<List<CoachClip>> call(String clientId) =>
      _repository.clipsForClient(clientId);
}

class SignClipUrl {
  const SignClipUrl(this._repository);

  final FormCheckRepository _repository;

  Future<String> call(String storagePath) => _repository.signedUrl(storagePath);
}

class MarkClipWatched {
  const MarkClipWatched(this._repository);

  final FormCheckRepository _repository;

  Future<void> call(String clipId) => _repository.markWatched(clipId);
}
