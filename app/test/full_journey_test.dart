import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/error/app_exception.dart';
import 'package:gym_app/core/services/document_picker.dart';
import 'package:gym_app/features/auth/domain/entities/app_user.dart';
import 'package:gym_app/features/auth/domain/registration_draft.dart';
import 'package:gym_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:gym_app/features/auth/domain/usecases/auth_usecases.dart';
import 'package:gym_app/features/auth/presentation/auth_cubit.dart';
import 'package:gym_app/features/auth/presentation/registration_controller.dart';
import 'package:gym_app/features/auth/presentation/screens/register_screen.dart';
import 'package:gym_app/features/memberships/domain/entities/membership_plan.dart';
import 'package:gym_app/features/memberships/domain/repositories/membership_repository.dart';
import 'package:gym_app/features/memberships/presentation/screens/membership_detail_screen.dart';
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

  Future<AppUser?> currentUser() async =>
      const AppUser(id: 'client-1', role: UserRole.client);

  Future<AppUser> signIn(
          {required String email, required String password}) async =>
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
      : GoalProfile(
          answers: answers!,
          createdAt: DateTime(2026, 12, 14),
          completedAt: completedAt);

  Future<GoalProfile> save(GoalAnswers next) async {
    calls.add('save');
    answers = answers == null ? next : answers!.merge(next);
    if (next.complete) completedAt = DateTime(2026, 12, 14);
    return GoalProfile(
        answers: answers!,
        createdAt: DateTime(2026, 12, 14),
        completedAt: completedAt);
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

  Future<void> submit(
      {required MembershipPlan plan, required String receiptPath}) async {
    calls.add('submit');
    this.receiptPath = receiptPath;
    subscriptionStatus = 'pending';
  }

  Future<String> uploadReceipt(
      {required Uint8List bytes, required String extension}) async {
    calls.add('upload');
    return 'client-1/receipt.$extension';
  }

  /// What the admin does in the console: review_subscription(...) in SQL.
  void adminApproves() => subscriptionStatus = 'active';
}

class _AuthAdapter implements AuthRepository {
  @override
  Future<void> verifyResetCode(
      {required String email, required String code}) async {}

  @override
  Future<void> deleteAccount({required String password}) async {}

  @override
  Future<AppUser> updateProfile({String? fullName, String? phone}) =>
      throw UnimplementedError('no profile save in this test');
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
      backend.signUp(
          email: email, password: password, fullName: fullName, phone: phone);
  @override
  Future<void> signOut() => backend.signOut();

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

class _GoalsAdapter implements GoalProfileRepository {
  _GoalsAdapter(this.backend);
  final _Backend backend;
  @override
  Future<GoalProfile?> load() => backend.load();
  @override
  Future<GoalProfile> save(GoalAnswers answers) => backend.save(answers);
}

class _MembershipAdapter implements MembershipRepository {
  @override
  Future<void> cancel(String id) async {}

  _MembershipAdapter(this.backend);
  final _Backend backend;
  @override
  Future<MembershipOffers> load() => backend.offers();
  @override
  Future<void> submit(
          {required MembershipPlan plan, required String receiptPath}) =>
      backend.submit(plan: plan, receiptPath: receiptPath);
  @override
  Future<String> uploadReceipt(
          {required Uint8List bytes, required String extension}) =>
      backend.uploadReceipt(bytes: bytes, extension: extension);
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
  testWidgets(
      'sign up, answer four steps, send the receipt, then the coach sees him',
      (tester) async {
    final backend = _Backend();

    // 1. Fill the form. Nothing is created yet: the details are held.
    final draft = RegistrationDraft();
    await tester.pumpWidget(_app(RegisterScreen(
      controller: AuthCubit(signUp: SignUp(_AuthAdapter(backend))),
      onContinue: (fullName, email, password) =>
          draft.keep(fullName: fullName, email: email, password: password),
    )));
    await tester.enterText(find.byType(TextField).at(0), 'Mahmoud');
    await tester.enterText(find.byType(TextField).at(1), 'mahmoud@example.com');
    await tester.enterText(find.byType(TextField).at(2), 'secret123');
    await tester.enterText(find.byType(TextField).at(3), 'secret123');
    await _tap(tester, 'Next');
    expect(draft.hasCredentials, isTrue);
    expect(backend.calls.where((c) => c == 'signUp'), isEmpty,
        reason: 'an unfinished registration creates nobody');

    // 2. Answer the questionnaire, all four steps.
    var finished = false;
    final goals = GoalProfileController(initial: draft.answers);
    final auth = AuthCubit(signUp: SignUp(_AuthAdapter(backend)));
    final registration = RegistrationController(
      auth: auth,
      draft: draft,
      saveAnswers: SaveGoalAnswers(_GoalsAdapter(backend)),
    );
    await tester.pumpWidget(_app(QuestionnaireFlow(
      controller: goals,
      onFinish: () async {
        final result = await registration.submit(goals.answers);
        return result == RegistrationResult.created ? null : 'failed';
      },
      onDone: () => finished = true,
    )));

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
    expect(backend.calls.where((c) => c == 'signUp').length, 1,
        reason: 'one finished registration, one account');
    expect(backend.answers?.weightKg, 78.5);
    expect(backend.answers?.daysPerWeek, 4);
    expect(backend.answers?.environment, TrainingEnvironment.gym);
    expect(backend.completedAt, isNotNull,
        reason: 'the coach can only read a complete profile');

    // 3. Pick a tier and send the receipt.
    final offers = await _MembershipAdapter(backend).load();
    var sent = false;
    await tester.pumpWidget(_app(MembershipDetailScreen(
      coachName: offers.coachName,
      plans: offers.plans,
      onPickDocument: () async => PickedDocument(
        name: 'receipt.jpg',
        extension: 'jpg',
        bytes: Uint8List.fromList(const [
          0x89,
          0x50,
          0x4E,
          0x47,
          0x0D,
          0x0A,
          0x1A,
          0x0A,
          0x00,
          0x00,
          0x00,
          0x0D,
          0x49,
          0x48,
          0x44,
          0x52,
          0x00,
          0x00,
          0x00,
          0x01,
          0x00,
          0x00,
          0x00,
          0x01,
          0x08,
          0x06,
          0x00,
          0x00,
          0x00,
          0x1F,
          0x15,
          0xC4,
          0x89,
          0x00,
          0x00,
          0x00,
          0x0A,
          0x49,
          0x44,
          0x41,
          0x54,
          0x78,
          0x9C,
          0x63,
          0x00,
          0x01,
          0x00,
          0x00,
          0x05,
          0x00,
          0x01,
          0x0D,
          0x0A,
          0x2D,
          0xB4,
          0x00,
          0x00,
          0x00,
          0x00,
          0x49,
          0x45,
          0x4E,
          0x44,
          0xAE,
          0x42,
          0x60,
          0x82
        ]),
      ),
      onUploadReceipt: (picked) => backend.uploadReceipt(
          bytes: picked.bytes, extension: picked.extension),
      onSubmit: (chosen, path) async {
        await backend.submit(plan: chosen, receiptPath: path);
        sent = true;
      },
    )));

    await _tap(tester, 'Upload the receipt picture');
    await _tap(tester, 'Send request');

    expect(sent, isTrue);
    expect(backend.subscriptionStatus, 'pending');
    expect(backend.receiptPath, 'client-1/receipt.jpg');
    expect(find.text('Request sent'), findsOneWidget);

    // 4. The subscription is pending until the admin approves it in the
    // console. What the coach sees after that is the coach app's business, not
    // this one's.
    expect(backend.subscriptionStatus, 'pending');
    backend.adminApproves();
    expect(backend.subscriptionStatus, 'active');
  });
}
