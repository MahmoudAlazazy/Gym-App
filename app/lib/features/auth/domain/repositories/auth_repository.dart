import '../entities/app_user.dart';

/// Sign in, sign up, sign out, and who is signed in now.
abstract interface class AuthRepository {
  /// The signed-in user with his profile row, or null when nobody is signed in.
  Future<AppUser?> currentUser();

  Future<AppUser> signIn({required String email, required String password});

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

  /// Checks the emailed code on its own, before a new password is asked for.
  Future<void> verifyResetCode({required String email, required String code});

  /// Sets a new password with the emailed code. The caller signs in after it.
  Future<void> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  });

  /// Saves the parts of the account the person owns. A null argument leaves
  /// that field as it was; an empty phone clears the number on file.
  Future<AppUser> updateProfile({String? fullName, String? phone});

  Future<void> signOut();

  /// Deletes the account on the server, with the password as the confirmation.
  /// The session ends with it, so there is nothing left to sign out of.
  Future<void> deleteAccount({required String password});
}
