import '../../../../core/services/document_picker.dart';
import '../entities/form_check_clip.dart';
import '../repositories/form_check_repository.dart';

/// The whole send in one call: upload, then the row that points at it.
///
/// The screen uses the two steps directly so a retry after a failed row insert
/// reuses the uploaded file; this exists for callers that only want the pair.
class SendFormCheckClip {
  const SendFormCheckClip(this._repository);

  final FormCheckRepository _repository;

  Future<FormCheckClip> call({
    required String exerciseName,
    required PickedDocument clip,
    int? durationSeconds,
    String? note,
  }) async {
    final path = await _repository.uploadClip(clip);
    return _repository.saveClip(
      storagePath: path,
      exerciseName: exerciseName,
      durationSeconds: durationSeconds,
      note: note,
    );
  }
}
