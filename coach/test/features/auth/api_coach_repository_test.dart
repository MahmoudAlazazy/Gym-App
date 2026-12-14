import 'dart:convert';

import 'package:fit_club_coach/core/error/app_exception.dart';
import 'package:fit_club_coach/core/network/api_client.dart';
import 'package:fit_club_coach/core/network/token_store.dart';
import 'package:fit_club_coach/features/auth/data/api_coach_repository.dart';
import 'package:fit_club_coach/features/auth/domain/coach_application_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// A server that answers the way the deployed API does, including its envelope.
class _Server {
  _Server({this.clientRole = false, this.mailFails = false});

  final bool clientRole;
  final bool mailFails;
  final List<String> paths = <String>[];

  http.Client get client => MockClient((request) async {
        paths.add('${request.method} ${request.url.path}');
        if (request.url.path == '/api/v1/auth/login') {
          return http.Response(
            jsonEncode({
              'data': {
                'access_token': 'access-1',
                'refresh_token': 'refresh-1',
                'user': {'id': 'u-1', 'email': 'coach@fitclub.app', 'role': clientRole ? 'client' : 'coach'},
              },
              'meta': {'request_id': 'r1'},
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        if (request.url.path == '/api/v1/coach/me' && request.method == 'GET') {
          if (clientRole) {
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
                'user': {'id': 'u-1', 'email': 'coach@fitclub.app', 'full_name': 'Mostafa', 'phone': null, 'avatar_url': null},
                'coach': {'user_id': 'u-1', 'headline': 'Strength', 'years_experience': 6, 'is_listed': true},
                'application': {'status': 'approved', 'submitted_at': '2026-12-01T10:00:00Z'},
                'approved': true,
              },
              'meta': {'request_id': 'r3'},
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        if (request.url.path == '/api/v1/auth/forgot-password') {
          if (mailFails) {
            return http.Response(
              jsonEncode({
                'error': {
                  'code': 'email_delivery_failed',
                  'message': 'The reset email could not be sent right now. Try again in a few minutes.',
                },
                'meta': {'request_id': 'r4'},
              }),
              502,
              headers: {'content-type': 'application/json'},
            );
          }
          return http.Response(jsonEncode({'data': {'status': 'reset_email_sent'}}), 200,
              headers: {'content-type': 'application/json'});
        }
        return http.Response(jsonEncode({'data': <String, Object?>{}}), 200,
            headers: {'content-type': 'application/json'});
      });
}

ApiCoachRepository _repo(_Server server, TokenStore tokens) => ApiCoachRepository(
      api: ApiClient(
        tokenStore: tokens,
        httpClient: server.client,
        baseUrl: 'https://api.example.test',
      ),
      tokens: tokens,
    );

void main() {
  test('signing in keeps the pair and reads the coach through the API', () async {
    final tokens = InMemoryTokenStore();
    final repo = _repo(_Server(), tokens);

    final profile = await repo.signIn(email: ' coach@fitclub.app ', password: 'secret');

    expect(profile.id, 'u-1');
    expect(profile.fullName, 'Mostafa');
    expect(profile.headline, 'Strength');
    expect(profile.yearsExperience, 6);
    expect(profile.application?.status, CoachApplicationStatus.approved);
    expect(await tokens.readAccessToken(), 'access-1');
    expect(await tokens.readRefreshToken(), 'refresh-1');
  });

  test('an account that is not a coach is signed in but told so', () async {
    final repo = _repo(_Server(clientRole: true), InMemoryTokenStore());

    final profile = await repo.signIn(email: 'client@fitclub.app', password: 'secret');

    expect(profile.isCoach, isFalse,
        reason: 'the gate shows the not-a-coach screen instead of an empty dashboard');
  });

  test('a reset mail that really failed comes back as a typed error', () async {
    final repo = _repo(_Server(mailFails: true), InMemoryTokenStore());

    await expectLater(
      repo.forgotPassword('coach@fitclub.app'),
      throwsA(isA<AppException>().having((e) => e.code, 'code', 'email_delivery_failed')),
    );
  });

  test('a coach with a pending coaches row and no application is waiting, not in', () async {
    final repo = _repo(_PendingCoachServer(), InMemoryTokenStore());

    final profile = await repo.signIn(email: 'new@fitclub.app', password: 'secret');

    expect(profile.isCoach, isTrue);
    expect(profile.application?.status, CoachApplicationStatus.pending,
        reason: 'the gate reads a pending approval as the waiting screen');
  });

  test('no stored token means no session and no network call', () async {
    final server = _Server();
    final repo = _repo(server, InMemoryTokenStore());

    expect(await repo.loadSignedIn(), isNull);
    expect(server.paths, isEmpty);
  });

  test('signing out revokes the refresh token and clears the store', () async {
    final tokens = InMemoryTokenStore();
    final server = _Server();
    final repo = _repo(server, tokens);
    await repo.signIn(email: 'coach@fitclub.app', password: 'secret');

    await repo.signOut();

    expect(await tokens.readAccessToken(), isNull);
    expect(server.paths, contains('POST /api/v1/auth/logout'));
  });
}

/// A coach created through the API: a pending coaches row, no application row.
class _PendingCoachServer extends _Server {
  @override
  http.Client get client => MockClient((request) async {
        if (request.url.path == '/api/v1/auth/login') {
          return http.Response(
            jsonEncode({
              'data': {
                'access_token': 'access-1',
                'refresh_token': 'refresh-1',
                'user': {'id': 'u-2', 'email': 'new@fitclub.app', 'role': 'coach'},
              },
              'meta': {'request_id': 'r1'},
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        return http.Response(
          jsonEncode({
            'data': {
              'user': {'id': 'u-2', 'email': 'new@fitclub.app', 'full_name': 'New Coach'},
              'coach': {'user_id': 'u-2', 'approval_status': 'pending', 'is_listed': true},
              'application': null,
              'approved': false,
            },
            'meta': {'request_id': 'r2'},
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      });
}
