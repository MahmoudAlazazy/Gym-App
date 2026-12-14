import '../../../../core/services/document_picker.dart';
import '../entities/form_check_clip.dart';
import '../repositories/form_check_repository.dart';

class SendFormCheckClip {
  const SendFormCheckClip(this._repository);

  final FormCheckRepository _repository;

  Future<FormCheckClip> call({
    required String exerciseName,
    required PickedDocument clip,
  }) =>
      _repository.send(exerciseName: exerciseName, clip: clip);
}
