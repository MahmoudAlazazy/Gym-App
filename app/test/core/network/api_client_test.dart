import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/error/app_exception.dart';
import 'package:gym_app/core/network/api_client.dart';
import 'package:gym_app/core/network/token_store.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  late InMemoryTokenStore tokens;

  setUp(() async {
    tokens = InMemoryTokenStore();
    await tokens.save(accessToken: 'access-1', refreshToken: 'refresh-1');
  });

  ApiClient clientWith(MockClient mock) => ApiClient(
      tokenStore: tokens, httpClient: mock, baseUrl: 'https://api.test');

  test('unwraps the data envelope', () async {
    final client = clientWith(MockClient((request) async {
      expect(request.headers['Authorization'], 'Bearer access-1');
      return http.Response(
          jsonEncode({
            'data': {'ok': true},
            'meta': {'request_id': 'r1'}
          }),
          200);
    }));

    final result = await client.get('/api/v1/auth/me');
    expect(result, {'ok': true});
  });

  test('turns the error envelope into an AppException with the server code',
      () async {
    final client = clientWith(MockClient((request) async => http.Response(
          jsonEncode({
            'error': {'code': 'role_forbidden', 'message': 'Refused'},
            'meta': {'request_id': 'r2'},
          }),
          403,
        )));

    await expectLater(
      client.get('/api/v1/coach/clients'),
      throwsA(isA<AppException>()
          .having((e) => e.code, 'code', 'role_forbidden')
          .having((e) => e.message, 'message', 'Refused')),
    );
  });

  test('refreshes once on 401 and replays the request', () async {
    var calls = 0;
    var refreshed = 0;
    final client = clientWith(MockClient((request) async {
      calls++;
      if (request.url.path == '/api/v1/auth/refresh') {
        refreshed++;
        return http.Response(
          jsonEncode({
            'data': {'access_token': 'access-2', 'refresh_token': 'refresh-2'},
          }),
          200,
        );
      }
      if (request.headers['Authorization'] == 'Bearer access-1') {
        return http.Response(
            jsonEncode({
              'error': {'code': 'unauthorized', 'message': 'expired'}
            }),
            401);
      }
      return http.Response(
          jsonEncode({
            'data': {'ok': true}
          }),
          200);
    }));

    final result = await client.get('/api/v1/client/home');
    expect(result, {'ok': true});
    expect(refreshed, 1);
    expect(calls, 3);
    expect(await tokens.readAccessToken(), 'access-2');
  });

  test('a failed refresh ends the session instead of looping', () async {
    var expired = 0;
    final client = ApiClient(
      tokenStore: tokens,
      baseUrl: 'https://api.test',
      onSessionExpired: () => expired++,
      httpClient: MockClient((request) async {
        if (request.url.path == '/api/v1/auth/refresh') {
          return http.Response(
              jsonEncode({
                'error': {'code': 'invalid_refresh_token', 'message': 'no'}
              }),
              401);
        }
        return http.Response(
            jsonEncode({
              'error': {'code': 'unauthorized', 'message': 'expired'}
            }),
            401);
      }),
    );

    await expectLater(
      client.get('/api/v1/client/home'),
      throwsA(
          isA<AppException>().having((e) => e.code, 'code', 'session_expired')),
    );
    expect(expired, 1);
    expect(await tokens.readAccessToken(), isNull);
  });

  test('a slow server becomes a timeout failure, not a hang', () async {
    final client = ApiClient(
      tokenStore: tokens,
      baseUrl: 'https://api.test',
      timeout: const Duration(milliseconds: 50),
      httpClient: MockClient((request) async {
        await Future<void>.delayed(const Duration(milliseconds: 300));
        return http.Response('{}', 200);
      }),
    );

    await expectLater(
      client.get('/api/v1/client/home'),
      throwsA(isA<AppException>().having((e) => e.code, 'code', 'timeout')),
    );
  });
}
