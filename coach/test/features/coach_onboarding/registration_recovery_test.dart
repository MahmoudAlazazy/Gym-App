import 'dart:convert';

import 'package:fit_club_coach/core/error/app_exception.dart';
import 'package:fit_club_coach/core/network/api_client.dart';
import 'package:fit_club_coach/core/network/token_store.dart';
import 'package:fit_club_coach/features/coach_onboarding/data/api_coach_application_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// Creating the coach account.
///
/// The account is created after the emailed code, so an address that is already
/// taken means a real account that belongs to somebody, not a half-finished
/// attempt of his own. The repository does not try to prove the account is his
/// by signing in with the password he just typed: it reports the address as
/// taken and leaves the screen to say so.

const String _register = '/api/v1/auth/register';

http.Client _client(Map<String, Object?> Function() onRegister) => MockClient((request) async {
      if (request.url.path != _register) {
        return http.Response('{"error":{"code":"not_found"}}', 404,
            headers: {'content-type': 'application/json'});
      }
      final body = onRegister();
      return http.Response(jsonEncode(body['body']), body['status'] as int,
          headers: {'content-type': 'application/json'});
    });

Map<String, Object?> _taken() => {
      'status': 409,
      'body': {
        'error': {
          'code': 'email_already_registered',
          'message': 'This email already has an account. Log in instead.',
        }
      },
    };

Map<String, Object?> _created() => {
      'status': 201,
      'body': {
        'data': {
          'access_token': 'a-token',
          'refresh_token': 'a-refresh',
          'user': {'id': 'u1', 'email': 'coach@fitclub.app', 'role': 'coach'},
        }
      },
    };

ApiCoachApplicationRepository _repository(http.Client client, SessionAwareTokenStore store) =>
    ApiCoachApplicationRepository(
      ApiClient(tokenStore: store, httpClient: client),
      store,
    );

void main() {
  test('a taken address comes back as a taken address, and no session is kept', () async {
    final store = SessionAwareTokenStore(InMemoryTokenStore());
    final repository = _repository(_client(_taken), store);

    await expectLater(
      repository.createAccount(email: 'coach@fitclub.app', password: 'right-one'),
      throwsA(isA<AppException>().having((e) => e.code, 'code', 'email_already_registered')),
    );
    expect(repository.hasSession, isFalse, reason: 'a refused account must not leave a session behind');
  });

  test('a fresh address creates the account and keeps the session it returns', () async {
    final store = SessionAwareTokenStore(InMemoryTokenStore());
    final repository = _repository(_client(_created), store);

    expect(await repository.createAccount(email: 'coach@fitclub.app', password: 'right-one'), isTrue);
    expect(repository.hasSession, isTrue, reason: 'the document upload rides on this bearer');
  });

  test('the address is trimmed and the role is the coach role', () async {
    late Map<String, dynamic> sent;
    final client = MockClient((request) async {
      sent = jsonDecode(request.body) as Map<String, dynamic>;
      return http.Response(jsonEncode(_created()['body']), 201,
          headers: {'content-type': 'application/json'});
    });
    final store = SessionAwareTokenStore(InMemoryTokenStore());

    await _repository(client, store).createAccount(email: '  coach@fitclub.app ', password: 'right-one');

    expect(sent['email'], 'coach@fitclub.app');
    expect(sent['role'], 'coach');
  });
}
