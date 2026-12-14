import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/error/app_exception.dart';
import 'package:gym_app/core/services/document_picker.dart';
import 'package:gym_app/features/auth/domain/entities/app_user.dart';
import 'package:gym_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:gym_app/features/auth/domain/usecases/auth_usecases.dart';
import 'package:gym_app/features/auth/presentation/auth_controller.dart';
import 'package:gym_app/features/auth/presentation/screens/register_screen.dart';
import 'package:gym_app/features/coach_clients/domain/entities/coach_client.dart';
import 'package:gym_app/features/coach_clients/domain/repositories/coach_clients_repository.dart';
import 'package:gym_app/features/coach_clients/domain/usecases/load_my_clients.dart';
import 'package:gym_app/features/memberships/domain/entities/membership_plan.dart';
import 'package:gym_app/features/memberships/domain/repositories/membership_repository.dart';
import 'package:gym_app/features/memberships/presentation/screens/membership_confirmation_screen.dart';
import 'package:gym_app/features/onboarding/domain/entities/goal_profile.dart';
import 'package:gym_app/features/onboarding/domain/repositories/goal_profile_repository.dart';
import 'package:gym_app/features/onboarding/domain/usecases/goal_usecases.dart';
import 'package:gym_app/features/onboarding/presentation/goal_profile_controller.dart';
import 'package:gym_app/features/onboarding/presentation/questionnaire_flow.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

/// The chain he asked for, as one test: a client signs up, answers the four
/// steps, sees the tier, sends the receipt, and is pending. Then the admin
/// approves and the coach's list has him with his goal.
///
/// The fake backend is a small in-memory stand-in, but nothing here is faked
/// inside the app: the same controllers, use cases and screens the real build
/// runs, with a repository that answers like the database would.

class _Backend {
  _Backend();

  static const String coachId = 'coach-1';

  GoalAnswers? answers;
  DateTime? completedAt;
  String? receiptPath;
  String subscriptionStatus = 'none';
  final List<String> calls = [];

  Future<AppUser?> currentUser() async => const AppUser(id: 'client-1', role: UserRole.client);

  Future<AppUser> signIn({required String email, required String password}) async =>
      const AppUser(id: 'client-1', role: UserRole.client);

  Future<SignUpOutcome> signUp({
    required String email,
    required String password,
    String? fullName,
    String? phone,
  }) async {
    calls.add('signUp');
    return const SignUpOutcome(
      user: AppUser(id: 'client-1', role: UserRole.client, fullName: 'Mahmoud'),
      needsConfirmation: false,
    );
  }

  Future<void> signOut() async {}

  Future<GoalProfile?> load() async => answers == null
      ? null
      : GoalProfile(answers: answers!, createdAt: DateTime(2026, 12, 14), completedAt: completedAt);

  Future<GoalProfile> save(GoalAnswers next) async {
    calls.add('save');
    answers = answers == null ? next : answers!.merge(next);
    if (next.complete) completedAt = DateTime(2026, 12, 14);
    return GoalProfile(answers: answers!, createdAt: DateTime(2026, 12, 14), completedAt: completedAt);
  }

  Future<MembershipOffers> offers() async => MembershipOffers(
        coachName: 'Ahmed Khaled',
        plans: [
          const MembershipPlan(
            id: 'plan-1',
            coachId: coachId,
            name: 'Pro',
            priceMinor: 129900,
            intervalMonths: 3,
          ),
        ],
        pending: subscriptionStatus == 'pending'
            ? ActiveMembership(
                planName: 'Pro',
                priceMinor: 129900,
                intervalMonths: 3,
                status: 'pending',
                receiptPath: receiptPath,
              )
            : null,
        active: subscriptionStatus == 'active'
            ? const ActiveMembership(
                planName: 'Pro',
                priceMinor: 129900,
                intervalMonths: 3,
                status: 'active',
              )
            : null,
      );

  Future<void> submit({required MembershipPlan plan, required String receiptPath}) async {
    calls.add('submit');
    this.receiptPath = receiptPath;
    subscriptionStatus = 'pending';
  }

  Future<String> uploadReceipt({required Uint8List bytes, required String extension}) async {
    calls.add('upload');
    return 'client-1/receipt.$extension';
  }

  /// What the admin does in the console: review_subscription(...) in SQL.
  void adminApproves() => subscriptionStatus = 'active';

  Future<List<CoachClient>> myClients() async {
    if (subscriptionStatus != 'active') return const [];
    return [
      CoachClient(
        id: 'client-1',
        fullName: 'Mahmoud',
        goal: answers?.goal?.dbValue,
        goalProfile: answers == null
            ? null
            : GoalProfile(
                answers: answers!,
                createdAt: DateTime(2026, 12, 14),
                completedAt: completedAt,
              ),
        programWeek: 1,
        programWeeks: 4,
        sessionsThisWeek: 2,
      ),
    ];
  }
}

class _AuthAdapter implements AuthRepository {
  _AuthAdapter(this.backend);
  final _Backend backend;
  @override
  Future<AppUser?> currentUser() => backend.currentUser();
  @override
  Future<AppUser> signIn({required String email, required String password}) =>
      backend.signIn(email: email, password: password);
  @override
  Future<SignUpOutcome> signUp({
    required String email,
    required String password,
    String? fullName,
    String? phone,
  }) =>
      backend.signUp(email: email, password: password, fullName: fullName, phone: phone);
  @override
  Future<void> signOut() => backend.signOut();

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

class _GoalsAdapter implements GoalProfileRepository {
  _GoalsAdapter(this.backend);
  final _Backend backend;
  @override
  Future<GoalProfile?> load() => backend.load();
  @override
  Future<GoalProfile> save(GoalAnswers answers) => backend.save(answers);
}

class _MembershipAdapter implements MembershipRepository {
  _MembershipAdapter(this.backend);
  final _Backend backend;
  @override
  Future<MembershipOffers> load() => backend.offers();
  @override
  Future<void> submit({required MembershipPlan plan, required String receiptPath}) =>
      backend.submit(plan: plan, receiptPath: receiptPath);
  @override
  Future<String> uploadReceipt({required Uint8List bytes, required String extension}) =>
      backend.uploadReceipt(bytes: bytes, extension: extension);
}

class _ClientsAdapter implements CoachClientsRepository {
  _ClientsAdapter(this.backend);
  final _Backend backend;
  @override
  Future<List<CoachClient>> myClients() => backend.myClients();
}

Widget _app(Widget home) => MaterialApp(
      locale: const Locale('en'),
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: home,
    );

Future<void> _tap(WidgetTester tester, String label) async {
  final finder = find.text(label);
  await tester.ensureVisible(finder.first);
  await tester.pumpAndSettle();
  await tester.tap(finder.first);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('sign up, answer four steps, send the receipt, then the coach sees him', (tester) async {
    final backend = _Backend();

    // 1. Sign up.
    var signedUp = false;
    await tester.pumpWidget(_app(RegisterScreen(
      controller: AuthController(signUp: SignUp(_AuthAdapter(backend))),
      onSignedUp: () => signedUp = true,
    )));
    await tester.enterText(find.byType(TextField).at(0), 'Mahmoud');
    await tester.enterText(find.byType(TextField).at(1), 'mahmoud@example.com');
    await tester.enterText(find.byType(TextField).at(2), 'secret123');
    await tester.enterText(find.byType(TextField).at(3), 'secret123');
    await _tap(tester, 'Next');
    expect(signedUp, isTrue);

    // 2. Answer the questionnaire, all four steps.
    var finished = false;
    final goals = GoalProfileController(
      load: LoadGoalProfile(_GoalsAdapter(backend)),
      save: SaveGoalAnswers(_GoalsAdapter(backend)),
    );
    await tester.pumpWidget(_app(QuestionnaireFlow(controller: goals, onDone: () => finished = true)));

    await tester.enterText(find.byType(TextField).at(0), '78.5');
    await tester.enterText(find.byType(TextField).at(1), '175');
    await tester.enterText(find.byType(TextField).at(2), '24');
    await _tap(tester, 'Build Muscle');
    await _tap(tester, 'Next');

    await tester.tap(find.text('3-4\nDays'));
    await _tap(tester, 'Next');

    await tester.tap(find.text('At the Gym'));
    await _tap(tester, 'Next');

    await _tap(tester, 'Finish');

    expect(finished, isTrue);
    expect(backend.answers?.weightKg, 78.5);
    expect(backend.answers?.daysPerWeek, 4);
    expect(backend.answers?.environment, TrainingEnvironment.gym);
    expect(backend.completedAt, isNotNull, reason: 'the coach can only read a complete profile');

    // 3. Pick a tier and send the receipt.
    final offers = await _MembershipAdapter(backend).load();
    final plan = offers.plans.single;
    var sent = false;
    await tester.pumpWidget(_app(MembershipConfirmationScreen(
      plan: plan,
      coachName: offers.coachName,
      onPickDocument: () async => PickedDocument(
        name: 'receipt.jpg',
        extension: 'jpg',
        bytes: Uint8List.fromList(const [0x89,0x50,0x4E,0x47,0x0D,0x0A,0x1A,0x0A,0x00,0x00,0x00,0x0D,0x49,0x48,0x44,0x52,0x00,0x00,0x00,0x01,0x00,0x00,0x00,0x01,0x08,0x06,0x00,0x00,0x00,0x1F,0x15,0xC4,0x89,0x00,0x00,0x00,0x0A,0x49,0x44,0x41,0x54,0x78,0x9C,0x63,0x00,0x01,0x00,0x00,0x05,0x00,0x01,0x0D,0x0A,0x2D,0xB4,0x00,0x00,0x00,0x00,0x49,0x45,0x4E,0x44,0xAE,0x42,0x60,0x82]),
      ),
      onUploadReceipt: (picked) =>
          backend.uploadReceipt(bytes: picked.bytes, extension: picked.extension),
      onSubmit: (path) async {
        await backend.submit(plan: plan, receiptPath: path);
        sent = true;
      },
    )));

    await _tap(tester, 'Upload the receipt picture');
    await _tap(tester, 'Send for review');

    expect(sent, isTrue);
    expect(backend.subscriptionStatus, 'pending');
    expect(backend.receiptPath, 'client-1/receipt.jpg');
    expect(find.text('WAITING FOR REVIEW'), findsOneWidget);

    // 4. The coach has nobody until the admin approves.
    final clients = LoadMyClients(_ClientsAdapter(backend));
    expect(await clients(), isEmpty);

    backend.adminApproves();
    final afterApproval = await clients();
    expect(afterApproval, hasLength(1));
    expect(afterApproval.single.fullName, 'Mahmoud');
    expect(afterApproval.single.goal, FitnessGoal.buildMuscle.dbValue,
        reason: 'the coach reads the goal the client answered');
  });
}
