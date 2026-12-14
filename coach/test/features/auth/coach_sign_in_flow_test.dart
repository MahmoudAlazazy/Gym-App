import 'dart:convert';

import 'package:fit_club_coach/core/di/app_scope.dart';
import 'package:fit_club_coach/core/network/api_client.dart';
import 'package:fit_club_coach/core/network/token_store.dart';
import 'package:fit_club_coach/features/auth/data/api_coach_repository.dart';
import 'package:fit_club_coach/features/auth/presentation/screens/sign_in_screen.dart';
import 'package:fit_club_coach/features/auth/presentation/session_controller.dart';
import 'package:fit_club_coach/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// The sign-in screen talking to the API repository, so the seam is proven at the
/// level the coach actually touches: type the email and the password, tap, and
/// the gate decides from the answer.
http.Client _server({required String approval, required bool isCoach}) =>
    MockClient((request) async {
      if (request.url.path == '/api/v1/auth/login') {
        return http.Response(
          jsonEncode({
            'data': {
              'access_token': 'access-1',
              'refresh_token': 'refresh-1',
              'user': {
                'id': 'u-9',
                'email': 'coach@fitclub.app',
                'role': isCoach ? 'coach' : 'client',
              },
            },
            'meta': {'request_id': 'r1'},
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      }
      if (!isCoach) {
        return http.Response(
          jsonEncode({
            'error': {'code': 'role_forbidden', 'message': 'Coach role required.'},
            'meta': {'request_id': 'r2'},
          }),
          403,
          headers: {'content-type': 'application/json'},
        );
      }
      return http.Response(
        jsonEncode({
          'data': {
            'user': {'id': 'u-9', 'email': 'coach@fitclub.app', 'full_name': 'Mostafa'},
            'coach': {'user_id': 'u-9', 'approval_status': approval, 'is_listed': true},
            'application': null,
            'approved': approval == 'approved',
          },
          'meta': {'request_id': 'r3'},
        }),
        200,
        headers: {'content-type': 'application/json'},
      );
    });

SessionController _session(http.Client client) {
  final tokens = InMemoryTokenStore();
  return SessionController(ApiCoachRepository(
    api: ApiClient(
      tokenStore: tokens,
      httpClient: client,
      baseUrl: 'https://api.example.test',
    ),
    tokens: tokens,
  ));
}

Future<void> _signIn(WidgetTester tester, SessionController session) async {
  await tester.pumpWidget(MaterialApp(
    locale: const Locale('en'),
    supportedLocales: const [Locale('en'), Locale('ar')],
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    home: SignInScreen(session: session),
  ));
  await tester.pumpAndSettle();
  await tester.enterText(find.byType(TextField).first, 'coach@fitclub.app');
  await tester.enterText(find.byType(TextField).at(1), 'Str0ngPassw0rd');
  await tester.pumpAndSettle();
  await tester.tap(find.text('Sign in'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('an approved coach signing in through the API reaches the app', (tester) async {
    final session = _session(_server(approval: 'approved', isCoach: true));

    await _signIn(tester, session);

    expect(session.stage, SessionStage.ready);
    expect(session.profile?.fullName, 'Mostafa');
  });

  testWidgets('a coach who is not approved yet lands on the waiting state', (tester) async {
    final session = _session(_server(approval: 'pending', isCoach: true));

    await _signIn(tester, session);

    expect(session.stage, SessionStage.notApproved,
        reason: 'the gate must not open a dashboard every save would be refused in');
  });

  testWidgets('a client account is told this app is not for it', (tester) async {
    final session = _session(_server(approval: 'approved', isCoach: false));

    await _signIn(tester, session);

    expect(session.stage, SessionStage.notCoach);
  });
}
