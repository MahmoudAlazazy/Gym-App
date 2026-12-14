import '../repositories/coach_application_repository.dart';

/// Stores the applicant's certificate or ID in the private coach-docs bucket and
/// returns the path to save on the application row.
class UploadCoachDocument {
  const UploadCoachDocument(this._repository);

  final CoachApplicationRepository _repository;

  Future<String> call({required List<int> bytes, required String extension}) =>
      _repository.uploadVerification(bytes: bytes, extension: extension);
}
