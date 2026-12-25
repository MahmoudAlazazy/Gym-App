import 'entities/coach_application.dart';

/// The application a coach fills in, and the rule for each step.
///
/// The screen knew both: which fields each step needs before Next, and how the
/// typed values become the row the API stores. Neither is a screen's business,
/// and both were only testable by driving a three-step form. They live here now,
/// with the same rules the screen had:
///
/// * step 1 - a name, an email, a phone, a date of birth and a country;
/// * step 2 - at least one speciality and years of experience that read as a
///   number (zero is a real answer: a newly certified coach has none);
/// * step 3 - the verification document.
class CoachApplicationForm {
  String fullName = '';
  String email = '';
  String phone = '';
  String yearsExperience = '';
  String certifications = '';
  String bio = '';
  String? verificationPath;
  DateTime? dateOfBirth;
  String? country;
  Set<String> specialities = <String>{};

  /// Whether Next is allowed on [step] (0-based, as the screen counts them).
  bool canAdvanceFrom(int step) {
    switch (step) {
      case 0:
        return fullName.trim().isNotEmpty &&
            email.trim().isNotEmpty &&
            phone.trim().isNotEmpty &&
            dateOfBirth != null &&
            (country?.trim().isNotEmpty ?? false);
      case 1:
        return specialities.isNotEmpty && (int.tryParse(yearsExperience.trim()) ?? -1) >= 0;
      default:
        return verificationPath?.isNotEmpty ?? false;
    }
  }

  /// The application as the API takes it: trimmed text, and an empty optional
  /// field as null rather than an empty string.
  CoachApplication toApplication() => CoachApplication(
        fullName: fullName.trim(),
        email: email.trim(),
        phone: phone.trim(),
        dateOfBirth: dateOfBirth,
        country: country,
        specialities: specialities.toList(),
        yearsExperience: int.tryParse(yearsExperience.trim()),
        certifications: certifications.trim(),
        bio: bio.trim(),
        verificationPath: verificationPath,
      );
}
