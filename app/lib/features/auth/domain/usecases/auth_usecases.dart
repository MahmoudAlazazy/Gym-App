import '../entities/app_user.dart';
import '../repositories/auth_repository.dart';

/// Restore the session the app was last in.
class LoadCurrentUser {
  const LoadCurrentUser(this._repository);

  final AuthRepository _repository;

  Future<AppUser?> call() => _repository.currentUser();
}

class SignIn {
  const SignIn(this._repository);

  final AuthRepository _repository;

  Future<AppUser> call({required String email, required String password}) =>
      _repository.signIn(email: email, password: password);
}

class SignUp {
  const SignUp(this._repository);

  final AuthRepository _repository;

  Future<SignUpOutcome> call({
    required String email,
    required String password,
    String? fullName,
    String? phone,
  }) =>
      _repository.signUp(
        email: email,
        password: password,
        fullName: fullName,
        phone: phone,
      );
}

class SignOut {
  const SignOut(this._repository);

  final AuthRepository _repository;

  Future<void> call() => _repository.signOut();
}

/// Finish the signup with the code from the email.
class VerifyEmail {
  const VerifyEmail(this._repository);

  final AuthRepository _repository;

  Future<AppUser> call({required String email, required String code}) =>
      _repository.verifyEmail(email: email, code: code);
}

/// Ask for a fresh code.
class ResendVerification {
  const ResendVerification(this._repository);

  final AuthRepository _repository;

  Future<void> call({required String email}) =>
      _repository.resendVerification(email: email);
}
