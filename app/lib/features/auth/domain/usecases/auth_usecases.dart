import 'package:fpdart/fpdart.dart';

import '../auth_failure.dart';
import '../entities/app_user.dart';
import '../repositories/auth_repository.dart';

/// Restore the session the app was last in.
class LoadCurrentUser {
  const LoadCurrentUser(this._repository);

  final AuthRepository _repository;

  Future<Either<AuthFailure, AppUser?>> call() =>
      guardAuth(_repository.currentUser);
}

class SignIn {
  const SignIn(this._repository);

  final AuthRepository _repository;

  Future<Either<AuthFailure, AppUser>> call(
          {required String email, required String password}) =>
      guardAuth(() => _repository.signIn(email: email, password: password));
}

class SignUp {
  const SignUp(this._repository);

  final AuthRepository _repository;

  Future<Either<AuthFailure, SignUpOutcome>> call({
    required String email,
    required String password,
    String? fullName,
    String? phone,
  }) =>
      guardAuth(() => _repository.signUp(
            email: email,
            password: password,
            fullName: fullName,
            phone: phone,
          ));
}

/// Save the parts of his own account he can change.
class UpdateProfile {
  const UpdateProfile(this._repository);

  final AuthRepository _repository;

  Future<Either<AuthFailure, AppUser>> call({String? fullName, String? phone}) =>
      guardAuth(
          () => _repository.updateProfile(fullName: fullName, phone: phone));
}

class SignOut {
  const SignOut(this._repository);

  final AuthRepository _repository;

  Future<Either<AuthFailure, Unit>> call() =>
      guardAuth(() async {
        await _repository.signOut();
        return unit;
      });
}

/// Finish the signup with the code from the email.
/// Deletes the signed-in account. The password is the confirmation the server
/// asks for, so a stolen phone cannot end the account on its own.
class DeleteAccount {
  const DeleteAccount(this._repository);

  final AuthRepository _repository;

  Future<Either<AuthFailure, Unit>> call({required String password}) =>
      guardAuth(() async {
        await _repository.deleteAccount(password: password);
        return unit;
      });
}

class VerifyEmail {
  const VerifyEmail(this._repository);

  final AuthRepository _repository;

  Future<Either<AuthFailure, AppUser>> call(
          {required String email, required String code}) =>
      guardAuth(() => _repository.verifyEmail(email: email, code: code));
}

/// Ask for a fresh code.
class ResendVerification {
  const ResendVerification(this._repository);

  final AuthRepository _repository;

  Future<Either<AuthFailure, Unit>> call({required String email}) =>
      guardAuth(() async {
        await _repository.resendVerification(email: email);
        return unit;
      });
}

/// Email a password reset code.
class ForgotPassword {
  const ForgotPassword(this._repository);

  final AuthRepository _repository;

  Future<Either<AuthFailure, Unit>> call({required String email}) =>
      guardAuth(() async {
        await _repository.forgotPassword(email: email);
        return unit;
      });
}

/// Check the emailed code before a new password is asked for.
class VerifyResetCode {
  const VerifyResetCode(this._repository);

  final AuthRepository _repository;

  Future<Either<AuthFailure, Unit>> call({
    required String email,
    required String code,
  }) =>
      guardAuth(() async {
        await _repository.verifyResetCode(email: email, code: code);
        return unit;
      });
}

/// Set a new password with the emailed code.
class ResetPassword {
  const ResetPassword(this._repository);

  final AuthRepository _repository;

  Future<Either<AuthFailure, Unit>> call({
    required String email,
    required String code,
    required String newPassword,
  }) =>
      guardAuth(() async {
        await _repository.resetPassword(
            email: email, code: code, newPassword: newPassword);
        return unit;
      });
}
