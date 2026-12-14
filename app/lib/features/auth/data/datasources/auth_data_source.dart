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

  Future<void> signOut();
}
