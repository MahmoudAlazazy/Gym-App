/// A coach's application to teach on the platform.
///
/// The account is a client until someone approves this. [status] is the only
/// thing that says whether he may take clients, and it is set by the database,
/// never by the app.
enum CoachApplicationStatus { draft, pending, approved, rejected }

class CoachApplication {
  const CoachApplication({
    this.fullName,
    this.email,
    this.phone,
    this.dateOfBirth,
    this.country,
    this.specialities = const [],
    this.yearsExperience,
    this.certifications,
    this.bio,
    this.verificationPath,
    this.status = CoachApplicationStatus.draft,
    this.reviewNote,
  });

  final String? fullName;
  final String? email;
  final String? phone;

  /// Date of birth, date only. Stored as a date column, sent as yyyy-mm-dd.
  final DateTime? dateOfBirth;

  /// Free text country name, chosen from the list the screen offers.
  final String? country;
  final List<String> specialities;
  final int? yearsExperience;
  final String? certifications;
  final String? bio;

  /// Storage path of the certificate or ID in the private `coach-docs` bucket.
  final String? verificationPath;
  final CoachApplicationStatus status;
  final String? reviewNote;

  bool get canSubmit =>
      (fullName?.trim().isNotEmpty ?? false) &&
      (email?.trim().isNotEmpty ?? false) &&
      (phone?.trim().isNotEmpty ?? false) &&
      dateOfBirth != null &&
      (country?.trim().isNotEmpty ?? false) &&
      specialities.isNotEmpty &&
      (yearsExperience ?? -1) >= 0 &&
      (bio?.trim().isNotEmpty ?? false) &&
      (verificationPath?.isNotEmpty ?? false);

  CoachApplication copyWith({
    String? fullName,
    String? email,
    String? phone,
    DateTime? dateOfBirth,
    String? country,
    List<String>? specialities,
    int? yearsExperience,
    String? certifications,
    String? bio,
    String? verificationPath,
    CoachApplicationStatus? status,
    String? reviewNote,
  }) {
    return CoachApplication(
      fullName: fullName ?? this.fullName,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      dateOfBirth: dateOfBirth ?? this.dateOfBirth,
      country: country ?? this.country,
      specialities: specialities ?? this.specialities,
      yearsExperience: yearsExperience ?? this.yearsExperience,
      certifications: certifications ?? this.certifications,
      bio: bio ?? this.bio,
      verificationPath: verificationPath ?? this.verificationPath,
      status: status ?? this.status,
      reviewNote: reviewNote ?? this.reviewNote,
    );
  }

  static CoachApplicationStatus statusFromWire(String value) {
    switch (value) {
      case 'pending':
        return CoachApplicationStatus.pending;
      case 'approved':
        return CoachApplicationStatus.approved;
      case 'rejected':
        return CoachApplicationStatus.rejected;
      default:
        return CoachApplicationStatus.draft;
    }
  }
}
