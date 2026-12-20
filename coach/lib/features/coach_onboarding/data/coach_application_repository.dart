

import '../domain/entities/coach_application.dart';

/// His application to teach on the platform: the same
/// `public.coach_applications` row the client app used to write.
///
/// The app can only ever put this row in `draft` or `pending`. `approved` is set
/// by approve_coach_application() and nothing else, which is what the whole
/// approval gate rests on.
abstract class CoachApplicationRepository {
  /// True when there is an account signed in, which is what an application row
  /// has to belong to.
  bool get hasSession;

  Future<CoachApplication?> loadMine();

  Future<void> save(CoachApplication application);

  Future<void> submit();

  /// Stores the verification document in the private `coach-docs` bucket and
  /// returns its path.
  Future<String> uploadDocument({required List<int> bytes, required String extension});

  /// Creates the account the application belongs to. Returns true when there is
  /// a session afterwards; false means the project wants the email confirmed
  /// first.
  Future<bool> createAccount({required String email, required String password});

  /// Finishes the signup with the code from the mail. True means the account
  /// now exists and the session is kept.
  Future<bool> verifyEmailCode({required String email, required String code});

  /// Sends a fresh code to an address that is still waiting.
  Future<void> resendVerificationCode(String email);
}
