import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/error/app_exception.dart';
import 'package:gym_app/features/auth/domain/entities/app_user.dart';
import 'package:gym_app/features/auth/domain/registration_draft.dart';
import 'package:gym_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:gym_app/features/auth/domain/usecases/auth_usecases.dart';
import 'package:gym_app/features/auth/presentation/auth_cubit.dart';
import 'package:gym_app/features/auth/presentation/registration_controller.dart';
import 'package:gym_app/features/onboarding/domain/entities/goal_profile.dart';
import 'package:gym_app/features/onboarding/domain/repositories/goal_profile_repository.dart';
import 'package:gym_app/features/onboarding/domain/usecases/goal_usecases.dart';

/// Registration creates the account at the end, once, and never twice.

class _Auth implements AuthRepository {
  @override
  Future<void> verifyResetCode(
      {required String email, required String code}) async {}

  @override
  Future<void> deleteAccount({required String password}) async {}

  @override
  Future<AppUser> updateProfile({String? fullName, String? phone}) =>
      throw UnimplementedError('no profile save in this test');
  _Auth({this.failWith, this.needsConfirmation = false});

  final AppException? failWith;
  final bool needsConfirmation;
  int signUps = 0;
  AppUser? signedIn;

  @override
  Future<AppUser?> currentUser() async => signedIn;

  @override
  Future<AppUser> signIn(
          {required String email, required String password}) async =>
      const AppUser(id: 'u1', role: UserRole.client);

  @override
  Future<SignUpOutcome> signUp({
    required String email,
    required String password,
    String? fullName,
    String? phone,
  }) async {
    signUps++;
    if (failWith != null) throw failWith!;
    if (needsConfirmation) {
      return const SignUpOutcome(user: null, needsConfirmation: true);
    }
    signedIn = AppUser(id: 'u1', role: UserRole.client, fullName: fullName);
    return SignUpOutcome(user: signedIn, needsConfirmation: false);
  }

  @override
  Future<void> signOut() async {}

  @override
  Future<AppUser> verifyEmail(
          {required String email, required String code}) async =>
      const AppUser(id: 'u1', role: UserRole.client);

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
  int saves = 0;
  GoalAnswers? stored;
  Object? failWith;

  @override
  Future<GoalProfile?> load() async => null;

  @override
  Future<GoalProfile> save(GoalAnswers answers) async {
    saves++;
    if (failWith != null) throw failWith!;
    stored = answers;
    return GoalProfile(
        answers: answers,
        createdAt: DateTime(2026, 12, 15),
        completedAt: DateTime(2026, 12, 15));
  }
}

const _answers = GoalAnswers(
  goal: FitnessGoal.buildMuscle,
  weightKg: 66,
  heightCm: 167,
  age: 24,
  daysPerWeek: 4,
  experience: ExperienceLevel.intermediate,
  environment: TrainingEnvironment.gym,
);

RegistrationDraft _draft() => RegistrationDraft()
  ..keep(
      fullName: 'Mahmoud Mohamed',
      email: 'mahmoud@example.com',
      password: 'secret123');

void main() {
  test('a finished registration creates one account and stores the answers',
      () async {
    final auth = _Auth();
    final goals = _Goals();
    final draft = _draft();
    final controller = RegistrationController(
      auth: AuthCubit(signUp: SignUp(auth)),
      draft: draft,
      saveAnswers: SaveGoalAnswers(goals),
    );

    final result = await controller.submit(_answers);

    expect(result, RegistrationResult.created);
    expect(auth.signUps, 1);
    expect(goals.saves, 1);
    expect(goals.stored?.daysPerWeek, 4);
    // The details do not linger once the account exists.
    expect(draft.hasCredentials, isFalse);
    expect(draft.email, isEmpty);
  });

  test('a refused address creates nobody and keeps what he typed', () async {
    final auth = _Auth(
        failWith:
            const AppException('User already registered', code: 'user_exists'));
    final goals = _Goals();
    final draft = _draft();
    final controller = RegistrationController(
      auth: AuthCubit(signUp: SignUp(auth)),
      draft: draft,
      saveAnswers: SaveGoalAnswers(goals),
    );

    final result = await controller.submit(_answers);

    expect(result, RegistrationResult.failed);
    expect(goals.saves, 0, reason: 'nothing is stored without an account');
    expect(controller.failureReason, isNotNull);
    expect(draft.email, 'mahmoud@example.com',
        reason: 'he should not retype the form');
  });

  test('an address that needs confirming stores nothing yet', () async {
    final auth = _Auth(needsConfirmation: true);
    final goals = _Goals();
    final controller = RegistrationController(
      auth: AuthCubit(signUp: SignUp(auth)),
      draft: _draft(),
      saveAnswers: SaveGoalAnswers(goals),
    );

    final result = await controller.submit(_answers);

    expect(result, RegistrationResult.needsConfirmation);
    expect(goals.saves, 0);
  });

  test('a failed answer save does not create a second account on retry',
      () async {
    final auth = _Auth();
    final goals = _Goals()
      ..failWith = const AppException('network down', code: 'network');
    final draft = _draft();
    final controller = RegistrationController(
      auth: AuthCubit(signUp: SignUp(auth)),
      draft: draft,
      saveAnswers: SaveGoalAnswers(goals),
    );

    final first = await controller.submit(_answers);
    expect(first, RegistrationResult.failed);
    expect(auth.signUps, 1);

    goals.failWith = null;
    final second = await controller.submit(_answers);

    expect(second, RegistrationResult.created);
    expect(auth.signUps, 1,
        reason: 'the account exists; the retry only finishes the save');
    expect(goals.saves, 2);
  });

  test('an empty draft never reaches the server', () async {
    final auth = _Auth();
    final goals = _Goals();
    final controller = RegistrationController(
      auth: AuthCubit(signUp: SignUp(auth)),
      draft: RegistrationDraft(),
      saveAnswers: SaveGoalAnswers(goals),
    );

    final result = await controller.submit(_answers);

    expect(result, RegistrationResult.failed);
    expect(auth.signUps, 0);
    expect(goals.saves, 0);
  });
}
