import '../../domain/entities/app_user.dart';

/// What the auth repository needs from whichever backend answers.
///
/// Two implementations exist while the app moves off Supabase:
/// [AuthRemoteDataSource] (the Supabase client) and [AuthApiDataSource] (the
/// FIT CLUB API). The repository and the screens do not care which one is
/// wired; the service locator picks it from the build configuration.
abstract class AuthDataSource {
  /// The signed-in account, or null when there is no session.
  Future<AppUser?> current();

  Future<AppUser> signIn({required String email, required String password});

  /// Registers the person. With email confirmation on, no session exists yet
  /// and the outcome says the app must wait for the code.
  Future<SignUpOutcome> signUp({
    required String email,
    required String password,
    String? fullName,
    String? phone,
  });

  /// Finishes a signup with the six-digit code from the email.
  Future<AppUser> verifyEmail({required String email, required String code});

  /// Sends a fresh code when the first one expired or never arrived.
  Future<void> resendVerification({required String email});

  /// Emails a password reset code and link.
  Future<void> forgotPassword({required String email});

  /// Checks the emailed code on its own, before the app asks for a new password.
  Future<void> verifyResetCode({required String email, required String code});

  /// Sets a new password with the emailed code.
  Future<void> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  });

  /// Deletes the account, with the password as the confirmation.
  Future<void> deleteAccount({required String password});

  /// Saves the parts of the account the person owns. A null argument leaves
  /// that field as it was; an empty phone clears the number on file.
  Future<AppUser> updateProfile({String? fullName, String? phone});

  Future<void> signOut();
}
