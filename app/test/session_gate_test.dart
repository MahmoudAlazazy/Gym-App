import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/error/app_exception.dart';
import 'package:gym_app/core/session/session_gate.dart';
import 'package:gym_app/features/auth/domain/entities/app_user.dart';
import 'package:gym_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:gym_app/features/auth/domain/usecases/auth_usecases.dart';
import 'package:gym_app/features/onboarding/domain/entities/goal_profile.dart';
import 'package:gym_app/features/onboarding/domain/repositories/goal_profile_repository.dart';
import 'package:gym_app/features/onboarding/domain/usecases/goal_usecases.dart';

/// Where the app opens, decided from what the database actually holds. These
/// are the client's entry points, pinned down without a screen or a server:
/// signed out, and a client with and without a questionnaire. The coach app is
/// a separate app now, so it has no destination here.

class _Auth implements AuthRepository {
  @override
  Future<void> verifyResetCode(
      {required String email, required String code}) async {}

  @override
  Future<void> deleteAccount({required String password}) async {}

  @override
  Future<AppUser> updateProfile({String? fullName, String? phone}) =>
      throw UnimplementedError('no profile save in this test');
  _Auth(this.user);
  final AppUser? user;

  @override
  Future<AppUser?> currentUser() async => user;

  @override
  Future<AppUser> signIn(
          {required String email, required String password}) async =>
      user!;

  @override
  Future<SignUpOutcome> signUp({
    required String email,
    required String password,
    String? fullName,
    String? phone,
  }) async =>
      SignUpOutcome(user: user, needsConfirmation: false);

  @override
  Future<void> signOut() async {}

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

class _Goals implements GoalProfileRepository {
  _Goals(this.profile);
  final GoalProfile? profile;

  @override
  Future<GoalProfile?> load() async => profile;
  @override
  Future<GoalProfile> save(GoalAnswers answers) async => profile!;
}

const _client = AppUser(id: 'u1', role: UserRole.client);

final _answers = GoalProfile(
  answers: const GoalAnswers(goal: FitnessGoal.buildMuscle, complete: true),
  createdAt: DateTime(2026, 12, 14),
  completedAt: DateTime(2026, 12, 14),
);

SessionGate _gate({
  AppUser? user,
  bool answered = true,
  bool signedOut = false,
}) =>
    SessionGate(
      loadCurrentUser: LoadCurrentUser(_Auth(signedOut ? null : user)),
      loadGoalProfile: LoadGoalProfile(_Goals(answered ? _answers : null)),
    );

void main() {
  test('nobody signed in opens the walkthrough', () async {
    final decision = await _gate(user: _client, signedOut: true).decide();
    expect(decision.destination, SessionDestination.onboarding);
  });

  test('a client with no questionnaire is sent to it, not to home', () async {
    final decision = await _gate(user: _client, answered: false).decide();
    expect(decision.destination, SessionDestination.clientQuestionnaire);
  });

  test('a client who answered opens the coach directory', () async {
    final decision = await _gate(user: _client).decide();
    expect(decision.destination, SessionDestination.clientStart);
  });

  test('with no backend at all the app starts the walkthrough', () async {
    final decision = await const SessionGate().decide();
    expect(decision.destination, SessionDestination.onboarding);
  });
}
