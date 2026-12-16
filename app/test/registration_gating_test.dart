import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/network/api_client.dart';
import 'package:gym_app/core/network/token_store.dart';
import 'package:gym_app/features/auth/data/datasources/auth_api_data_source.dart';
import 'package:gym_app/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:gym_app/features/auth/domain/registration_draft.dart';
import 'package:gym_app/features/auth/domain/usecases/auth_usecases.dart';
import 'package:gym_app/features/auth/presentation/auth_controller.dart';
import 'package:gym_app/features/auth/presentation/registration_controller.dart';
import 'package:gym_app/features/auth/presentation/screens/register_screen.dart';
import 'package:gym_app/features/onboarding/data/datasources/api_goal_profile_data_source.dart';
import 'package:gym_app/features/onboarding/domain/entities/goal_profile.dart';
import 'package:gym_app/features/onboarding/domain/usecases/goal_usecases.dart';
import 'package:gym_app/features/onboarding/presentation/goal_profile_controller.dart';
import 'package:gym_app/features/onboarding/presentation/questionnaire_flow.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// Registration is gated on the whole flow, proven at the wire and not at the
/// screen: which requests the app's own widgets send, and when.
///
/// The API client here is the real one, pointed at a recording client that
/// answers with the live server's shapes, so a request that would go out is
/// counted whether or not the screen looks happy.

class _Wire {
  final List<String> calls = <String>[];

  int count(String methodAndPath) =>
      calls.where((c) => c == methodAndPath).length;

  late final http.Client client = MockClient((request) async {
    calls.add('${request.method} ${request.url.path}');
    Object? data;
    if (request.url.path == '/api/v1/auth/register') {
      data = {
        'status': 'account_created',
        'user': {
          'id': 'u1',
          'email': 'live@example.test',
          'role': 'client',
          'full_name': 'Live Proof',
          'status': 'active',
        },
        'access_token': 'a' * 40,
        'refresh_token': 'r' * 40,
      };
    } else if (request.url.path == '/api/v1/client/goal-profile') {
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      data = {
        'profile': {
          'id': 'g1',
          'client_id': 'u1',
          'goal': body['goal'],
          'weight_kg': '66.0',
          'height_cm': '167.0',
          'age': 24,
          'days_per_week': 4,
          'created_at': '2026-12-15T00:00:00.000Z',
          'injuries': <Object?>[],
          'place': 'gym',
          'experience_level': 'intermediate',
        },
        'suggested_target': null,
        'message': 'Saved.',
      };
    }
    return http.Response(
      jsonEncode({
        'data': data,
        'meta': {'request_id': 'r1'}
      }),
      200,
      headers: {'content-type': 'application/json'},
    );
  });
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
  testWidgets('no request leaves the app until the last step, then exactly two',
      (tester) async {
    final wire = _Wire();
    final tokens = InMemoryTokenStore();
    final api = ApiClient(
        tokenStore: tokens,
        baseUrl: 'https://api.test',
        httpClient: wire.client);
    final auth = AuthController(
        signUp: SignUp(AuthRepositoryImpl(AuthApiDataSource(api, tokens))));
    final draft = RegistrationDraft();

    await tester.pumpWidget(_app(RegisterScreen(
      controller: auth,
      onContinue: (fullName, email, password) =>
          draft.keep(fullName: fullName, email: email, password: password),
    )));
    await tester.enterText(find.byType(TextField).at(0), 'Live Proof');
    await tester.enterText(find.byType(TextField).at(1), 'live@example.test');
    await tester.enterText(find.byType(TextField).at(2), 'Str0ngPassw0rd');
    await tester.enterText(find.byType(TextField).at(3), 'Str0ngPassw0rd');
    await _tap(tester, 'Next');

    expect(draft.hasCredentials, isTrue);
    expect(wire.calls, isEmpty, reason: 'the form itself sends nothing');

    final goals = GoalProfileController(initial: draft.answers);
    final registration = RegistrationController(
      auth: auth,
      draft: draft,
      saveAnswers: SaveGoalAnswers(ApiGoalProfileDataSource(api)),
    );
    var done = false;
    await tester.pumpWidget(_app(QuestionnaireFlow(
      controller: goals,
      onFinish: () async {
        final result = await registration.submit(goals.answers);
        return result == RegistrationResult.created ? null : 'failed';
      },
      onDone: () => done = true,
    )));

    // Step 1: goal. Stopping here leaves nothing behind.
    await tester.enterText(find.byType(TextField).at(0), '66');
    await tester.enterText(find.byType(TextField).at(1), '167');
    await tester.enterText(find.byType(TextField).at(2), '24');
    await _tap(tester, 'Build Muscle');
    await _tap(tester, 'Next');
    expect(wire.calls, isEmpty,
        reason: 'abandoning after the goal step creates nobody');

    // Step 2: training days.
    await tester.tap(find.text('3-4\nDays'));
    await _tap(tester, 'Next');
    expect(wire.calls, isEmpty,
        reason: 'abandoning after the days step creates nobody');

    // Step 3: where he trains.
    await tester.tap(find.text('At the Gym'));
    await _tap(tester, 'Next');
    expect(wire.calls, isEmpty,
        reason: 'abandoning before the last step creates nobody');

    // Step 4: the last one. Now, and only now, the account is created.
    await _tap(tester, 'Finish');

    expect(done, isTrue);
    expect(wire.count('POST /api/v1/auth/register'), 1);
    expect(wire.count('POST /api/v1/client/goal-profile'), 1);
    expect(
      wire.calls.indexOf('POST /api/v1/auth/register'),
      lessThan(wire.calls.indexOf('POST /api/v1/client/goal-profile')),
      reason: 'the answers need the session the sign-up returns',
    );
    expect(wire.calls.length, 2,
        reason: 'one account, one answer save, nothing else');
  });

  testWidgets('a refused address keeps the answers and creates nobody',
      (tester) async {
    final wire = _Wire();
    final tokens = InMemoryTokenStore();
    // The server says no: the same shape the live API uses for a taken address.
    final refusing = MockClient((request) async => http.Response(
          jsonEncode({
            'error': {
              'code': 'email_taken',
              'message': 'That email already has an account'
            },
          }),
          409,
          headers: {'content-type': 'application/json'},
        ));
    final api = ApiClient(
        tokenStore: tokens, baseUrl: 'https://api.test', httpClient: refusing);
    final auth = AuthController(
        signUp: SignUp(AuthRepositoryImpl(AuthApiDataSource(api, tokens))));
    final draft = RegistrationDraft()
      ..keep(
          fullName: 'Live Proof',
          email: 'taken@example.test',
          password: 'Str0ngPassw0rd');
    final goals = GoalProfileController();
    final registration = RegistrationController(
      auth: auth,
      draft: draft,
      saveAnswers: SaveGoalAnswers(ApiGoalProfileDataSource(api)),
    );
    String? problem;
    var done = false;

    await tester.pumpWidget(_app(QuestionnaireFlow(
      controller: goals,
      onFinish: () async {
        final result = await registration.submit(const GoalAnswers(
            goal: FitnessGoal.buildMuscle,
            weightKg: 66,
            heightCm: 167,
            age: 24));
        problem = result == RegistrationResult.created ? null : 'refused';
        return problem;
      },
      onDone: () => done = true,
    )));

    await tester.enterText(find.byType(TextField).at(0), '66');
    await tester.enterText(find.byType(TextField).at(1), '167');
    await tester.enterText(find.byType(TextField).at(2), '24');
    await _tap(tester, 'Build Muscle');
    await _tap(tester, 'Next');
    await tester.tap(find.text('3-4\nDays'));
    await _tap(tester, 'Next');
    await tester.tap(find.text('At the Gym'));
    await _tap(tester, 'Next');
    await _tap(tester, 'Finish');

    expect(problem, 'refused');
    expect(done, isFalse, reason: 'nobody moves on without an account');
    expect(draft.email, 'taken@example.test',
        reason: 'he should not retype the form');
    expect(wire.calls, isEmpty);
  });
}
