// The session controller: restoring, signing in, and a sign-up that needs a
// confirmed address before anybody is signed in.
import 'package:flutter_test/flutter_test.dart';

import 'package:gym_app/core/error/app_exception.dart';
import 'package:gym_app/features/auth/domain/entities/app_user.dart';
import 'package:gym_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:gym_app/features/auth/domain/usecases/auth_usecases.dart';
import 'package:gym_app/features/auth/presentation/auth_cubit.dart';

class _FakeAuth implements AuthRepository {
  @override
  Future<void> verifyResetCode(
      {required String email, required String code}) async {}

  @override
  Future<void> deleteAccount({required String password}) async {}

  @override
  Future<AppUser> updateProfile({String? fullName, String? phone}) =>
      throw UnimplementedError('no profile save in this test');
  _FakeAuth({this.signedIn, this.needsConfirmation = false, this.error});

  AppUser? signedIn;
  final bool needsConfirmation;
  final Object? error;
  int signOuts = 0;

  @override
  Future<AppUser?> currentUser() async {
    if (error != null) throw error!;
    return signedIn;
  }

  @override
  Future<AppUser> signIn(
      {required String email, required String password}) async {
    if (error != null) throw error!;
    return const AppUser(
        id: 'u1', role: UserRole.client, fullName: 'Mahmoud Ali');
  }

  @override
  Future<SignUpOutcome> signUp({
    required String email,
    required String password,
    String? fullName,
    String? phone,
  }) async {
    if (error != null) throw error!;
    if (needsConfirmation) return const SignUpOutcome(needsConfirmation: true);
    return const SignUpOutcome(
      needsConfirmation: false,
      user: AppUser(id: 'u1', role: UserRole.client),
    );
  }

  @override
  Future<void> signOut() async {
    signOuts += 1;
    signedIn = null;
  }

  @override
  Future<AppUser> verifyEmail(
          {required String email, required String code}) async =>
      await currentUser() ??
      (throw const AppException('nothing signed in', code: 'auth'));

  @override
  Future<void> resendVerification({required String email}) async {}

  @override
  Future<void> forgotPassword({required String email}) async {}

  @override
  Future<void> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  }) async {}
}

void main() {
  test('restores the signed-in user and his first name', () async {
    final repo = _FakeAuth(
      signedIn: const AppUser(
          id: 'u1', role: UserRole.coach, fullName: 'Ahmed Khaled'),
    );
    final controller = AuthCubit(loadCurrentUser: LoadCurrentUser(repo));
    await controller.restore();
    expect(controller.state.user?.firstName, 'Ahmed');
    expect(controller.state.user?.isCoach, isTrue);
    expect(controller.state.failure, isNull);
  });

  test('a failed sign-in records the error and leaves nobody signed in',
      () async {
    final repo =
        _FakeAuth(error: const AppException('Invalid login', code: 'auth'));
    final controller = AuthCubit(signIn: SignIn(repo));
    final ok = await controller.signIn(email: 'a@b.co', password: 'wrong');
    expect(ok, isFalse);
    expect(controller.state.user, isNull);
    expect(controller.state.failure?.message, 'Invalid login');
    expect(controller.state.busy, isFalse);
  });

  test('a sign-up that needs confirmation signs nobody in and says so',
      () async {
    final repo = _FakeAuth(needsConfirmation: true);
    final controller = AuthCubit(signUp: SignUp(repo));
    await controller.signUp(email: 'a@b.co', password: 'secret1');
    expect(controller.state.user, isNull);
    expect(controller.state.needsConfirmation, isTrue);
  });

  test('signing out clears the user', () async {
    final repo =
        _FakeAuth(signedIn: const AppUser(id: 'u1', role: UserRole.client));
    final controller = AuthCubit(
      loadCurrentUser: LoadCurrentUser(repo),
      signOut: SignOut(repo),
    );
    await controller.restore();
    expect(controller.state.user, isNotNull);
    await controller.signOut();
    expect(controller.state.user, isNull);
    expect(repo.signOuts, 1);
  });

  test('with no use cases it reports demo and does nothing', () async {
    final controller = AuthCubit();
    expect(controller.state.isDemo, isTrue);
    expect(await controller.signIn(email: 'a@b.co', password: 'x'), isFalse);
    expect(controller.state.user, isNull);
  });
}
