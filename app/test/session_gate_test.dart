import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/error/app_exception.dart';
import 'package:gym_app/core/session/session_gate.dart';
import 'package:gym_app/features/auth/domain/entities/app_user.dart';
import 'package:gym_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:gym_app/features/auth/domain/usecases/auth_usecases.dart';
import 'package:gym_app/features/coach_onboarding/domain/entities/coach_application.dart';
import 'package:gym_app/features/coach_onboarding/domain/repositories/coach_application_repository.dart';
import 'package:gym_app/features/coach_onboarding/domain/usecases/load_my_coach_application.dart';
import 'package:gym_app/features/onboarding/domain/entities/goal_profile.dart';
import 'package:gym_app/features/onboarding/domain/repositories/goal_profile_repository.dart';
import 'package:gym_app/features/onboarding/domain/usecases/goal_usecases.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Where the app opens, decided from what the database actually holds. These
/// are the four journeys' entry points, pinned down without a screen or a
/// server: signed out, a coach waiting, an approved coach, a client with and
/// without a questionnaire, and the case where file 16 was never run.

class _Auth implements AuthRepository {
  _Auth(this.user);
  final AppUser? user;

  @override
  Future<AppUser?> currentUser() async => user;

  @override
  Future<AppUser> signIn({required String email, required String password}) async => user!;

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
  Future<AppUser> verifyEmail({required String email, required String code}) async =>
      await currentUser() ?? (throw const AppException('nothing signed in', code: 'auth'));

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

class _Applications implements CoachApplicationRepository {
  _Applications(this.application, {this.missingTable = false});
  final CoachApplication? application;
  final bool missingTable;

  @override
  Future<CoachApplication?> mine() async {
    if (missingTable) {
      throw const PostgrestException(
          message: 'relation "public.coach_applications" does not exist', code: '42P01');
    }
    return application;
  }

  @override
  Future<void> save(CoachApplication application) async {}
  @override
  Future<String> uploadVerification({required List<int> bytes, required String extension}) async => '';
  @override
  Future<void> submit() async {}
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
const _coach = AppUser(id: 'u2', role: UserRole.coach);

final _answers = GoalProfile(
  answers: const GoalAnswers(goal: FitnessGoal.buildMuscle, complete: true),
  createdAt: DateTime(2026, 12, 14),
  completedAt: DateTime(2026, 12, 14),
);

SessionGate _gate({
  AppUser? user,
  CoachApplication? application,
  bool missingTable = false,
  bool answered = true,
  bool signedOut = false,
}) =>
    SessionGate(
      loadCurrentUser: LoadCurrentUser(_Auth(signedOut ? null : user)),
      loadMyCoachApplication: LoadMyCoachApplication(_Applications(application, missingTable: missingTable)),
      loadGoalProfile: LoadGoalProfile(_Goals(answered ? _answers : null)),
    );

CoachApplication _application(CoachApplicationStatus status) =>
    CoachApplication(status: status, fullName: 'Mahmoud');

void main() {
  test('nobody signed in opens the walkthrough', () async {
    final decision = await _gate(user: _client, signedOut: true).decide();
    expect(decision.destination, SessionDestination.onboarding);
  });

  test('a client with no questionnaire is sent to it, not to home', () async {
    final decision = await _gate(user: _client, answered: false).decide();
    expect(decision.destination, SessionDestination.clientQuestionnaire);
  });

  test('a client who answered opens home', () async {
    final decision = await _gate(user: _client).decide();
    expect(decision.destination, SessionDestination.clientHome);
  });

  test('a pending coach application reopens on pending, not on the form', () async {
    final decision = await _gate(
      user: _client,
      application: _application(CoachApplicationStatus.pending),
    ).decide();
    expect(decision.destination, SessionDestination.coachPending);
  });

  test('an approved application opens the client list even before the role catches up', () async {
    final decision = await _gate(
      user: _client,
      application: _application(CoachApplicationStatus.approved),
    ).decide();
    expect(decision.destination, SessionDestination.coachClients);
  });

  test('an unfinished draft returns to the form', () async {
    final decision = await _gate(
      user: _client,
      application: _application(CoachApplicationStatus.draft),
    ).decide();
    expect(decision.destination, SessionDestination.coachApplicationForm);
  });

  test('a coach role goes straight to his clients', () async {
    final decision = await _gate(user: _coach).decide();
    expect(decision.destination, SessionDestination.coachClients);
  });

  test('a missing file 16 is named, not hidden behind the onboarding form', () async {
    final decision = await _gate(user: _client, missingTable: true).decide();
    expect(decision.destination, SessionDestination.missingSchema);
    expect(decision.missingFile, SessionGate.coachApplicationsFile);
  });

  test('with no backend at all the app starts the walkthrough', () async {
    final decision = await const SessionGate().decide();
    expect(decision.destination, SessionDestination.onboarding);
  });
}
