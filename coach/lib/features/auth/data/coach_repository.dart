import 'dart:typed_data';


import '../domain/coach_profile.dart';

/// The coach's account: who is signed in, his profile row, and his public coach
/// row. Nothing here decides what he may do; the database policies do.
abstract class CoachRepository {
  CoachProfile? get cachedProfile;

  Future<CoachProfile?> loadSignedIn();

  Future<CoachProfile> signIn({required String email, required String password});

  Future<void> signOut();

  /// Emails a six-digit recovery code to a coach address.
  Future<void> forgotPassword(String email);

  /// Checks the code on its own, before the app asks for a new password.
  Future<void> verifyResetCode({required String email, required String code});

  /// Sets a new password from that code. The caller signs in after it.
  Future<void> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  });

  Future<CoachProfile> saveProfile({
    String? fullName,
    String? phone,
    String? headline,
    String? bio,
    String? specialty,
    String? city,
    int? yearsExperience,
  });

  Future<String> uploadAvatar({required Uint8List bytes, required String extension});
}
