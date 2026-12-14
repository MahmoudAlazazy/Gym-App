import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/error/app_exception.dart';
import 'package:gym_app/features/auth/domain/entities/app_user.dart';
import 'package:gym_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:gym_app/features/auth/domain/usecases/auth_usecases.dart';
import 'package:gym_app/features/auth/presentation/auth_controller.dart';

const _client = AppUser(id: 'u1', role: UserRole.client, fullName: 'Mahmoud');

/// A repository that behaves the way the server does: signup leaves the account
/// pending, the right code finishes it, a wrong one is refused.
class _FakeAuthRepository implements AuthRepository {
  _FakeAuthRepository({this.expectedCode = '123456'});

  final String expectedCode;
  final List<String> resentTo = <String>[];
  bool signupNeedsConfirmation = true;

  @override
  Future<AppUser?> currentUser() async => null;

  @override
  Future<AppUser> signIn({required String email, required String password}) async => _client;

  @override
  Future<SignUpOutcome> signUp({
    required String email,
    required String password,
    String? fullName,
    String? phone,
  }) async =>
      SignUpOutcome(user: signupNeedsConfirmation ? null : _client, needsConfirmation: signupNeedsConfirmation);

  @override
  Future<AppUser> verifyEmail({required String email, required String code}) async {
    if (code != expectedCode) {
      throw const AppException('That code is wrong or expired.', code: 'bad_code');
    }
    return _client;
  }

  @override
  Future<void> resendVerification({required String email}) async {
    resentTo.add(email);
  }

  @override
  Future<void> signOut() async {}
}

AuthController _controllerFor(_FakeAuthRepository repo) => AuthController(
      signUp: SignUp(repo),
      signIn: SignIn(repo),
      signOut: SignOut(repo),
      verifyEmail: VerifyEmail(repo),
      resendVerification: ResendVerification(repo),
    );

void main() {
  test('a signup that needs a code remembers which address is waiting', () async {
    final repo = _FakeAuthRepository();
    final controller = _controllerFor(repo);

    await controller.signUp(email: ' a@b.co ', password: 'secret1');

    expect(controller.needsConfirmation, isTrue);
    expect(controller.user, isNull);
    expect(controller.pendingEmail, 'a@b.co');
  });

  test('the right code signs the person in and clears the waiting state', () async {
    final repo = _FakeAuthRepository();
    final controller = _controllerFor(repo);
    await controller.signUp(email: 'a@b.co', password: 'secret1');

    final ok = await controller.verifyEmail('123456');

    expect(ok, isTrue);
    expect(controller.user?.id, 'u1');
    expect(controller.needsConfirmation, isFalse);
    expect(controller.pendingEmail, isNull);
    expect(controller.failure, isNull);
  });

  test('a wrong code reports the server reason and keeps the address waiting', () async {
    final repo = _FakeAuthRepository();
    final controller = _controllerFor(repo);
    await controller.signUp(email: 'a@b.co', password: 'secret1');

    final ok = await controller.verifyEmail('000000');

    expect(ok, isFalse);
    expect(controller.user, isNull);
    expect(controller.needsConfirmation, isTrue);
    expect(controller.pendingEmail, 'a@b.co');
    expect(controller.failure, isA<AppException>());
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
}
