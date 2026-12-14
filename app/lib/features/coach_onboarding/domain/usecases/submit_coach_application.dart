import '../../../../core/error/app_exception.dart';
import '../entities/coach_application.dart';
import '../repositories/coach_application_repository.dart';

/// Saves what the applicant filled in and, when he presses the final button,
/// submits it for review.
///
/// The rule that matters: this can put an application in `pending`. It cannot
/// make anyone a coach. That happens on approval, in the database, by someone
/// with the service role.
class SubmitCoachApplication {
  const SubmitCoachApplication(this._repository);

  final CoachApplicationRepository _repository;

  Future<void> save(CoachApplication application) => _repository.save(application);

  Future<void> submit(CoachApplication application) async {
    if ((application.fullName ?? '').trim().isEmpty) {
      throw const AppException('a full name is required', code: 'incomplete');
    }
    if ((application.email ?? '').trim().isEmpty) {
      throw const AppException('an email address is required', code: 'incomplete');
    }
    if ((application.phone ?? '').trim().isEmpty) {
      throw const AppException('a phone number is required', code: 'incomplete');
    }
    if (application.dateOfBirth == null) {
      throw const AppException('a date of birth is required', code: 'incomplete');
    }
    if ((application.country ?? '').trim().isEmpty) {
      throw const AppException('a country is required', code: 'incomplete');
    }
    if (application.specialities.isEmpty) {
      throw const AppException('choose at least one speciality', code: 'incomplete');
    }
    if ((application.yearsExperience ?? -1) < 0) {
      throw const AppException('years of experience is required', code: 'incomplete');
    }
    if ((application.bio ?? '').trim().isEmpty) {
      throw const AppException('a short bio is required', code: 'incomplete');
    }
    if ((application.verificationPath ?? '').isEmpty) {
      throw const AppException('a certificate or ID is required before submitting', code: 'incomplete');
    }
    await _repository.save(application);
    await _repository.submit();
  }
}
