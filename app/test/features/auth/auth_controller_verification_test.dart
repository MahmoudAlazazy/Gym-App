import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/error/app_exception.dart';
import 'package:gym_app/features/auth/domain/entities/app_user.dart';
import 'package:gym_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:gym_app/features/auth/domain/usecases/auth_usecases.dart';
import 'package:gym_app/features/auth/presentation/auth_cubit.dart';

const _client = AppUser(id: 'u1', role: UserRole.client, fullName: 'Mahmoud');

/// A repository that behaves the way the server does: signup leaves the account
/// pending, the right code finishes it, a wrong one is refused.
class _FakeAuthRepository implements AuthRepository {
  @override
  Future<void> verifyResetCode(
      {required String email, required String code}) async {}

  @override
  Future<void> deleteAccount({required String password}) async {}

  @override
  Future<AppUser> updateProfile({String? fullName, String? phone}) =>
      throw UnimplementedError('no profile save in this test');
  static const String expectedCode = '123456';
  final List<String> resentTo = <String>[];
  final List<String> resetRequestedFor = <String>[];
  final List<String> newPasswords = <String>[];
  bool signupNeedsConfirmation = true;

  @override
  Future<AppUser?> currentUser() async => null;

  @override
  Future<AppUser> signIn(
          {required String email, required String password}) async =>
      _client;

  @override
  Future<SignUpOutcome> signUp({
    required String email,
    required String password,
    String? fullName,
    String? phone,
  }) async =>
      SignUpOutcome(
          user: signupNeedsConfirmation ? null : _client,
          needsConfirmation: signupNeedsConfirmation);

  @override
  Future<AppUser> verifyEmail(
      {required String email, required String code}) async {
    if (code != expectedCode) {
      throw const AppException('That code is wrong or expired.',
          code: 'bad_code');
    }
    return _client;
  }

  @override
  Future<void> resendVerification({required String email}) async {
    resentTo.add(email);
  }

  @override
  Future<void> forgotPassword({required String email}) async {
    resetRequestedFor.add(email);
  }

  @override
  Future<void> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  }) async {
    if (code != expectedCode) {
      throw const AppException('That reset code is not correct.',
          code: 'bad_code');
    }
    newPasswords.add(newPassword);
  }

  @override
  Future<void> signOut() async {}
}

AuthCubit _controllerFor(_FakeAuthRepository repo) => AuthCubit(
      signUp: SignUp(repo),
      signIn: SignIn(repo),
      signOut: SignOut(repo),
      verifyEmail: VerifyEmail(repo),
      resendVerification: ResendVerification(repo),
      forgotPassword: ForgotPassword(repo),
      verifyResetCode: VerifyResetCode(repo),
    resetPassword: ResetPassword(repo),
    );

void main() {
  test('a signup that needs a code remembers which address is waiting',
      () async {
    final repo = _FakeAuthRepository();
    final controller = _controllerFor(repo);

    await controller.signUp(email: ' a@b.co ', password: 'secret1');

    expect(controller.state.needsConfirmation, isTrue);
    expect(controller.state.user, isNull);
    expect(controller.state.pendingEmail, 'a@b.co');
  });

  test('the right code signs the person in and clears the waiting state',
      () async {
    final repo = _FakeAuthRepository();
    final controller = _controllerFor(repo);
    await controller.signUp(email: 'a@b.co', password: 'secret1');

    final ok = await controller.verifyEmail('123456');

    expect(ok, isTrue);
    expect(controller.state.user?.id, 'u1');
    expect(controller.state.needsConfirmation, isFalse);
    expect(controller.state.pendingEmail, isNull);
    expect(controller.state.failure, isNull);
  });

  test('a wrong code reports the server reason and keeps the address waiting',
      () async {
    final repo = _FakeAuthRepository();
    final controller = _controllerFor(repo);
    await controller.signUp(email: 'a@b.co', password: 'secret1');

    final ok = await controller.verifyEmail('000000');

    expect(ok, isFalse);
    expect(controller.state.user, isNull);
    expect(controller.state.needsConfirmation, isTrue);
    expect(controller.state.pendingEmail, 'a@b.co');
    expect(controller.state.failure, isNotNull);
  });

  test('asking for another code goes to the address that is waiting', () async {
    final repo = _FakeAuthRepository();
    final controller = _controllerFor(repo);
    await controller.signUp(email: 'a@b.co', password: 'secret1');

    expect(await controller.resendVerification(), isTrue);
    expect(repo.resentTo, ['a@b.co']);
  });

  test('with no pending signup there is nothing to verify or resend', () async {
    final repo = _FakeAuthRepository();
    final controller = _controllerFor(repo);

    expect(await controller.verifyEmail('123456'), isFalse);
    expect(await controller.resendVerification(), isFalse);
    expect(repo.resentTo, isEmpty);
  });

  test(
      'a reset asks for the code and then signs the person in with the new password',
      () async {
    final repo = _FakeAuthRepository();
    final controller = _controllerFor(repo);

    expect(await controller.requestPasswordReset(' a@b.co '), isTrue);
    expect(repo.resetRequestedFor, ['a@b.co']);

    final ok = await controller.resetPassword('123456', 'new-secret');

    expect(ok, isTrue,
        reason: 'a successful reset ends in a session, not at a login screen');
    expect(repo.newPasswords, ['new-secret']);
    expect(controller.state.user?.id, 'u1');
    expect(controller.state.failure, isNull);
  });

  test('a wrong reset code says so and leaves nobody signed in', () async {
    final repo = _FakeAuthRepository();
    final controller = _controllerFor(repo);
    await controller.requestPasswordReset('a@b.co');

    final ok = await controller.resetPassword('000000', 'new-secret');

    expect(ok, isFalse);
    expect(controller.state.user, isNull);
    expect(controller.state.failure, isNotNull);
    expect(repo.newPasswords, isEmpty);
  });

  test('resetting without asking for a code first does nothing', () async {
    final repo = _FakeAuthRepository();
    final controller = _controllerFor(repo);

    expect(await controller.resetPassword('123456', 'new-secret'), isFalse);
    expect(repo.newPasswords, isEmpty);
  });
}
