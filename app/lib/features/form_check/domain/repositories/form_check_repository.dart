import '../../../../core/services/document_picker.dart';
import '../entities/form_check_clip.dart';

/// Sending a form-check clip to the client's coach.
abstract interface class FormCheckRepository {
  Future<FormCheckClip> send({
    required String exerciseName,
    required PickedDocument clip,
  });
}
