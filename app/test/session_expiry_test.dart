import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/error/app_exception.dart';
import 'package:gym_app/core/network/api_client.dart';
import 'package:gym_app/core/network/token_store.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// A session that cannot be refreshed is over, and the app has to hear it once.
void main() {
  test('a 401 with a refused refresh ends the session and says so once',
      () async {
    final tokens = InMemoryTokenStore();
    await tokens.save(accessToken: 'old-access', refreshToken: 'old-refresh');
    var expired = 0;
    final client = MockClient((request) async {
      if (request.url.path.endsWith('/auth/refresh')) {
        return http.Response(
            jsonEncode({
              'error': {'code': 'unauthorized', 'message': 'no'}
            }),
            401);
      }
      return http.Response(
          jsonEncode({
            'error': {'code': 'unauthorized', 'message': 'no'}
          }),
          401);
    });
    final api = ApiClient(
      tokenStore: tokens,
      httpClient: client,
      baseUrl: 'https://api.test',
      onSessionExpired: () => expired++,
    );

    await expectLater(
      api.get('/api/v1/auth/me'),
      throwsA(isA<AppException>()
          .having((e) => e.code, 'code', 'session_expired')),
    );
    expect(expired, 1, reason: 'the app hears about it exactly once');
    expect(await tokens.readAccessToken(), isNull,
        reason: 'the dead tokens are gone');
    expect(await tokens.readRefreshToken(), isNull);
  });

  test('a 401 that a refresh rescues is not an expired session', () async {
    final tokens = InMemoryTokenStore();
    await tokens.save(accessToken: 'old-access', refreshToken: 'old-refresh');
    var expired = 0;
    var calls = 0;
    final client = MockClient((request) async {
      calls++;
      if (request.url.path.endsWith('/auth/refresh')) {
        return http.Response(
            jsonEncode({
              'data': {
                'access_token': 'new-access',
                'refresh_token': 'new-refresh',
              }
            }),
            200);
      }
      if (calls == 1) {
        return http.Response(
            jsonEncode({
              'error': {'code': 'unauthorized', 'message': 'no'}
            }),
            401);
      }
      return http.Response(jsonEncode({'data': {'ok': true}}), 200);
    });
    final api = ApiClient(
      tokenStore: tokens,
      httpClient: client,
      baseUrl: 'https://api.test',
      onSessionExpired: () => expired++,
    );

    final data = await api.get('/api/v1/auth/me');
    expect(data, {'ok': true});
    expect(expired, 0, reason: 'a rescued session is not an ended one');
    expect(await tokens.readAccessToken(), 'new-access');
  });
}
