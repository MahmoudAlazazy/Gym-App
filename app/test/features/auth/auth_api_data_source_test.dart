import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/network/api_client.dart';
import 'package:gym_app/core/network/token_store.dart';
import 'package:gym_app/features/auth/data/datasources/auth_api_data_source.dart';
import 'package:gym_app/features/auth/domain/entities/app_user.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  late InMemoryTokenStore tokens;
  late List<http.Request> seen;

  setUp(() {
    tokens = InMemoryTokenStore();
    seen = <http.Request>[];
  });

  AuthApiDataSource sourceWith(MockClient mock) => AuthApiDataSource(
        ApiClient(
            tokenStore: tokens, httpClient: mock, baseUrl: 'https://api.test'),
        tokens,
      );

  http.Response ok(Map<String, dynamic> data) => http.Response(
        jsonEncode({
          'data': data,
          'meta': {'request_id': 'r1'}
        }),
        200,
        headers: {'content-type': 'application/json'},
      );

  test('a signup asks for a confirmation code and keeps no session', () async {
    final source = sourceWith(MockClient((request) async {
      seen.add(request);
      return ok({
        'status': 'verification_sent',
        'email': 'a@b.co',
        'role': 'client',
        'code_ttl_minutes': 30,
      });
    }));

    final outcome = await source.signUp(
      email: ' a@b.co ',
      password: 'secret1',
      fullName: 'Mahmoud',
      phone: '01000000000',
    );

    expect(outcome.needsConfirmation, isTrue);
    expect(outcome.user, isNull);
    expect(await tokens.readAccessToken(), isNull);

    final body = jsonDecode(seen.single.body) as Map<String, dynamic>;
    expect(seen.single.url.path, '/api/v1/auth/register');
    expect(body['email'], 'a@b.co');
    expect(body['full_name'], 'Mahmoud');
    expect(body['phone'], '01000000000');
    expect(body['role'], 'client');
  });

  test(
      'a coach signup asks the server for the coach role, which is still gated there',
      () async {
    final source = sourceWith(MockClient((request) async {
      seen.add(request);
      return ok(
          {'status': 'verification_sent', 'email': 'c@b.co', 'role': 'coach'});
    }));

    await source.signUp(
        email: 'c@b.co', password: 'secret1', role: UserRole.coach);

    expect((jsonDecode(seen.single.body) as Map<String, dynamic>)['role'],
        'coach');
  });

  test('confirming the code stores the pair and returns the account', () async {
    final source = sourceWith(MockClient((request) async {
      seen.add(request);
      return ok({
        'user': {
          'id': 'u1',
          'email': 'a@b.co',
          'role': 'client',
          'full_name': 'Mahmoud Mohamed',
          'phone': '01000000000',
        },
        'access_token': 'access-1',
        'refresh_token': 'refresh-1',
      });
    }));

    final user = await source.verifyEmail(email: 'a@b.co', code: ' 123456 ');

    expect(user.id, 'u1');
    expect(user.role, UserRole.client);
    expect(user.firstName, 'Mahmoud');
    expect(await tokens.readAccessToken(), 'access-1');
    expect(await tokens.readRefreshToken(), 'refresh-1');
    expect(seen.single.url.path, '/api/v1/auth/verify-email');
    expect((jsonDecode(seen.single.body) as Map<String, dynamic>)['code'],
        '123456');
  });

  test('login stores the pair and reads the account beside it', () async {
    final source = sourceWith(MockClient((request) async {
      seen.add(request);
      return ok({
        'id': 'u2',
        'email': 'c@b.co',
        'role': 'coach',
        'full_name': 'Coach',
        'access_token': 'access-2',
        'refresh_token': 'refresh-2',
      });
    }));

    final user = await source.signIn(email: 'c@b.co', password: 'secret1');

    expect(user.role, UserRole.coach);
    expect(await tokens.readAccessToken(), 'access-2');
    expect(seen.single.url.path, '/api/v1/auth/login');
  });

  test('no stored token means no session, without a network call', () async {
    var calls = 0;
    final source = sourceWith(MockClient((request) async {
      calls++;
      return ok({
        'user': {'id': 'u1', 'role': 'client'}
      });
    }));

    expect(await source.current(), isNull);
    expect(calls, 0);
  });

  test('the signed-in account comes from /auth/me', () async {
    await tokens.save(accessToken: 'access-3', refreshToken: 'refresh-3');
    final source = sourceWith(MockClient((request) async {
      expect(request.headers['Authorization'], 'Bearer access-3');
      return ok({
        'user': {'id': 'u3', 'role': 'admin', 'full_name': 'Super Admin'},
        'coach': null,
      });
    }));

    final user = await source.current();

    expect(user!.id, 'u3');
    expect(user.role, UserRole.admin);
  });

  test('signing out revokes the refresh token and clears the store', () async {
    await tokens.save(accessToken: 'access-4', refreshToken: 'refresh-4');
    final source = sourceWith(MockClient((request) async {
      seen.add(request);
      return http.Response('', 204);
    }));

    await source.signOut();

    expect(await tokens.readAccessToken(), isNull);
    expect(await tokens.readRefreshToken(), isNull);
    expect(seen.single.url.path, '/api/v1/auth/logout');
    expect(
        (jsonDecode(seen.single.body) as Map<String, dynamic>)['refresh_token'],
        'refresh-4');
  });

  test('signing out clears the store even when the server refuses', () async {
    await tokens.save(accessToken: 'access-5', refreshToken: 'refresh-5');
    final source = sourceWith(MockClient((request) async => http.Response(
          jsonEncode({
            'error': {'code': 'unauthorized', 'message': 'gone'},
            'meta': {'request_id': 'r9'},
          }),
          401,
        )));

    await source.signOut();

    expect(await tokens.readAccessToken(), isNull);
  });
}
