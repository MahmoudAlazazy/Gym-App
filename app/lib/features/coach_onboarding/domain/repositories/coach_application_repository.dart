import '../entities/coach_application.dart';

abstract interface class CoachApplicationRepository {
  Future<CoachApplication?> mine();

  /// Writes the answers so far. Draft rows are only ever the applicant's own.
  Future<void> save(CoachApplication application);

  /// Uploads the certificate or ID to the private bucket and returns its path.
  Future<String> uploadVerification({
    required List<int> bytes,
    required String extension,
  });

  /// Marks the application pending. The status the database accepts is
  /// 'pending' only; 'approved' is not reachable from the app.
  Future<void> submit();
}
