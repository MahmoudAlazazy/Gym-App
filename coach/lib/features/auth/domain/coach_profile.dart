import 'coach_application_state.dart';

/// The signed-in coach: his account row plus the public coach row.
///
/// Every field that the database may leave empty is nullable, and the UI shows
/// a dash rather than an invented value.
class CoachProfile {
  const CoachProfile({
    required this.id,
    this.fullName,
    this.phone,
    this.avatarUrl,
    this.role = 'coach',
    this.headline,
    this.bio,
    this.specialty,
    this.city,
    this.yearsExperience,
    this.rating,
    this.clientsCount,
    this.isListed = true,
    this.application,
  });

  final String id;
  final String? fullName;
  final String? phone;
  final String? avatarUrl;

  /// 'client', 'coach' or 'admin'. The coach app refuses anything but 'coach'.
  final String role;

  final String? headline;
  final String? bio;
  final String? specialty;
  final String? city;
  final int? yearsExperience;
  final double? rating;
  final int? clientsCount;
  final bool isListed;

  /// His coach application, when he has one. A coach who is not approved yet
  /// carries this so the gate can say what he is waiting on.
  final CoachApplicationState? application;

  bool get isCoach => role == 'coach';

  String get displayName {
    final name = fullName?.trim();
    if (name == null || name.isEmpty) return '';
    return name;
  }

  CoachProfile copyWith({
    String? fullName,
    String? phone,
    String? avatarUrl,
    String? headline,
    String? bio,
    String? specialty,
    String? city,
    int? yearsExperience,
  }) {
    return CoachProfile(
      id: id,
      fullName: fullName ?? this.fullName,
      phone: phone ?? this.phone,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      role: role,
      headline: headline ?? this.headline,
      bio: bio ?? this.bio,
      specialty: specialty ?? this.specialty,
      city: city ?? this.city,
      yearsExperience: yearsExperience ?? this.yearsExperience,
      rating: rating,
      clientsCount: clientsCount,
      isListed: isListed,
      application: application,
    );
  }
}
