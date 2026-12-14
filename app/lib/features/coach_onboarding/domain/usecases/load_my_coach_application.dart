import '../entities/coach_application.dart';
import '../repositories/coach_application_repository.dart';

/// The applicant's own row, or null when he never started one.
///
/// This is what lets the app reopen on the truth: pending, approved, rejected or
/// nothing at all, instead of a fresh form that looks like the first launch.
class LoadMyCoachApplication {
  const LoadMyCoachApplication(this._repository);

  final CoachApplicationRepository _repository;

  Future<CoachApplication?> call() => _repository.mine();
}
