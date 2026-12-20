import 'dart:convert';

import 'package:fit_club_coach/core/network/api_client.dart';
import 'package:fit_club_coach/core/network/token_store.dart';
import 'package:fit_club_coach/features/coach_onboarding/data/api_coach_application_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// A registration whose address is already taken.
///
/// The account is created on the last step of the flow, before the document and
/// the application go up, so an attempt that stops after the account exists
/// leaves exactly this state behind: the next try can never register again. The
/// repository answers it by proving the account is his - the same password opens
/// it - and carrying on, and refuses to adopt an account that is somebody else's.

const String _register = '/api/v1/auth/register';
const String _login = '/api/v1/auth/login';

http.Client _client({
  required Map<String, Object?> Function() onRegister,
  required Map<String, Object?> Function() onLogin,
}) =>
    MockClient((request) async {
      final body = request.url.path == _register ? onRegister() : onLogin();
      final status = body['status'] as int;
      final payload = body['body'];
      return http.Response(jsonEncode(payload), status,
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

Map<String, Object?> _tokens() => {
      'status': 200,
      'body': {
        'data': {'access_token': 'a-token', 'refresh_token': 'a-refresh'}
      },
    };

Map<String, Object?> _wrongPassword() => {
      'status': 401,
      'body': {
        'error': {'code': 'unauthorized', 'message': 'Wrong email or password.'}
      },
    };

void main() {
  test('a taken address with the right password continues the registration',
      () async {
    final store = SessionAwareTokenStore(InMemoryTokenStore());
    final repository = ApiCoachApplicationRepository(
      ApiClient(
        tokenStore: store,
        httpClient: _client(onRegister: _taken, onLogin: _tokens),
      ),
      store,
    );

    expect(await repository.createAccount(email: 'coach@fitclub.app', password: 'right-one'), isTrue);
    expect(repository.hasSession, isTrue, reason: 'the session was not kept');
  });

  test('a taken address with a wrong password adopts nothing', () async {
    final store = SessionAwareTokenStore(InMemoryTokenStore());
    final repository = ApiCoachApplicationRepository(
      ApiClient(
        tokenStore: store,
        httpClient: _client(onRegister: _taken, onLogin: _wrongPassword),
      ),
      store,
    );

    expect(await repository.createAccount(email: 'coach@fitclub.app', password: 'guess'), isFalse);
    expect(repository.hasSession, isFalse);
  });
}
