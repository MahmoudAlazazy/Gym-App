import 'package:fit_club_coach/core/error/app_exception.dart';
import 'package:fit_club_coach/features/auth/data/coach_repository.dart';
import 'package:fit_club_coach/features/auth/domain/coach_profile.dart';
import 'package:fit_club_coach/features/auth/presentation/session_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

/// The session's two P0 rules.
///
/// 1. A sign-out lands signed out even when the network refuses the revoke: the
///    stored pair is already gone, so keeping him inside the app would be a
///    session the app cannot use.
/// 2. A failed sign-in is classified by the API's code, not by the wording of
///    its message.

class _Repo implements CoachRepository {
  _Repo({this.signOutThrows = false, this.signInError});

  final bool signOutThrows;
  final Object? signInError;
  int signOuts = 0;

  @override
  CoachProfile? get cachedProfile => null;

  @override
  Future<CoachProfile?> loadSignedIn() async => null;

  @override
  Future<CoachProfile> signIn({required String email, required String password}) async {
    final error = signInError;
    if (error != null) throw error;
    return const CoachProfile(id: 'u-1', role: 'coach');
  }

  @override
  Future<void> signOut() async {
    signOuts++;
    if (signOutThrows) throw const AppException('No connection.', code: 'network');
  }

  @override
  Future<void> forgotPassword(String email) async {}

  @override
  Future<void> verifyResetCode({required String email, required String code}) async {}

  @override
  Future<void> resetPassword(
      {required String email, required String code, required String newPassword}) async {}

  @override
  Future<CoachProfile> saveProfile({
    String? fullName,
    String? phone,
    String? headline,
    String? bio,
    String? specialty,
    String? city,
    int? yearsExperience,
  }) async =>
      const CoachProfile(id: 'u-1', role: 'coach');

  @override
  Future<String> uploadAvatar({required List<int> bytes, required String extension}) async => '';
}

void main() {
  test('signing out lands signed out even when the revoke fails', () async {
    final cubit = SessionCubit(_Repo(signOutThrows: true));
    await cubit.signOut();
    expect(cubit.state.stage, SessionStage.signedOut);
    await cubit.close();
  });

  test('a wrong password is a wrong password, whatever the message says', () async {
    final cubit = SessionCubit(_Repo(
        signInError: const AppException('Wrong email or password.', code: 'unauthorized')));
    expect(await cubit.signIn(email: 'coach@fitclub.app', password: 'nope'), isFalse);
    expect(cubit.state.failure, SignInFailure.invalidCredentials);
    await cubit.close();
  });

  test('a timeout is the network, even when the message mentions a password', () async {
    final cubit = SessionCubit(_Repo(
        signInError: const AppException('The password server took too long.', code: 'timeout')));
    await cubit.signIn(email: 'coach@fitclub.app', password: 'right');
    expect(cubit.state.failure, SignInFailure.network);
    await cubit.close();
  });

  test('an account that is not a coach is told so', () async {
    final cubit = SessionCubit(
        _Repo(signInError: const AppException('Not a coach.', code: 'role_forbidden')));
    await cubit.signIn(email: 'client@fitclub.app', password: 'right');
    expect(cubit.state.failure, SignInFailure.notCoach);
    await cubit.close();
  });
}
