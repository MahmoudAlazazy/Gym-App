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

  Future<void> signOut();
}
