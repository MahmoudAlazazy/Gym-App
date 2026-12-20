import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/error/app_exception.dart';
import '../../domain/entities/app_user.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/auth_data_source.dart';

/// One [AppException] out of the data layer, whatever the provider threw.
class AuthRepositoryImpl implements AuthRepository {
  const AuthRepositoryImpl(this._remote);

  final AuthDataSource _remote;

  @override
  Future<AppUser?> currentUser() => _guard(_remote.current);

  @override
  Future<AppUser> signIn({required String email, required String password}) =>
      _guard(() => _remote.signIn(email: email, password: password));

  @override
  Future<SignUpOutcome> signUp({
    required String email,
    required String password,
    String? fullName,
    String? phone,
  }) =>
      _guard(() => _remote.signUp(
            email: email,
            password: password,
            fullName: fullName,
            phone: phone,
          ));

  @override
  Future<AppUser> verifyEmail({required String email, required String code}) =>
      _guard(() => _remote.verifyEmail(email: email, code: code));

  @override
  Future<void> resendVerification({required String email}) =>
      _guard(() => _remote.resendVerification(email: email));

  @override
  Future<void> forgotPassword({required String email}) =>
      _guard(() => _remote.forgotPassword(email: email));

  @override
  Future<void> verifyResetCode({required String email, required String code}) =>
      _guard(() => _remote.verifyResetCode(email: email, code: code));

  @override
  Future<void> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  }) =>
      _guard(() => _remote.resetPassword(
          email: email, code: code, newPassword: newPassword));

  @override
  Future<AppUser> updateProfile({String? fullName, String? phone}) =>
      _guard(() => _remote.updateProfile(fullName: fullName, phone: phone));

  @override
  Future<void> signOut() => _guard(_remote.signOut);

  @override
  Future<void> deleteAccount({required String password}) =>
      _guard(() => _remote.deleteAccount(password: password));

  Future<T> _guard<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on AppException {
      rethrow;
    } on AuthException catch (e) {
      throw AppException(e.message, code: e.code ?? 'auth');
    } on PostgrestException catch (e) {
      throw AppException(e.message, code: e.code ?? 'backend');
    } catch (e) {
      throw AppException(e.toString(), code: 'unknown');
    }
  }
}
