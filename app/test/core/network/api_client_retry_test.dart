import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/error/app_exception.dart';
import 'package:gym_app/core/network/api_client.dart';
import 'package:gym_app/core/network/token_store.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// A read that failed is not a read that found nothing. A free instance that
/// went to sleep answers 502, or answers nothing at all for half a minute; one
/// more try is usually all it needs.
void main() {
  late InMemoryTokenStore tokens;

  setUp(() async {
    tokens = InMemoryTokenStore();
    await tokens.save(accessToken: 'access-1', refreshToken: 'refresh-1');
  });

  ApiClient clientWith(http.Client mock) => ApiClient(
      tokenStore: tokens, httpClient: mock, baseUrl: 'https://api.test');

  test('a 502 from a waking server is retried and the read succeeds', () async {
    var calls = 0;
    final client = clientWith(MockClient((request) async {
      calls++;
      if (calls == 1) return http.Response('bad gateway', 502);
      return http.Response(jsonEncode({'data': {'coaches': <String>[]}}), 200);
    }));

    final result = await client.get('/api/v1/client/coaches');
    expect(calls, 2);
    expect(result, {'coaches': <String>[]});
  });

  test('a read that times out twice and then answers is not an error',
      () async {
    var calls = 0;
    final client = clientWith(MockClient((request) async {
      calls++;
      if (calls < 3) throw TimeoutException('cold start');
      return http.Response(jsonEncode({'data': {'ok': true}}), 200);
    }));

    expect(await client.get('/api/v1/client/coaches'), {'ok': true});
    expect(calls, 3);
  });

  test('a read that never answers ends as timeout, after three tries',
      () async {
    var calls = 0;
    final client = clientWith(MockClient((request) async {
      calls++;
      throw TimeoutException('cold start');
    }));

    await expectLater(
        client.get('/api/v1/client/coaches'),
        throwsA(isA<AppException>()
            .having((e) => e.code, 'code', 'timeout')));
    expect(calls, 3);
  });

  test('a write is never retried: a repeated swap is a second swap', () async {
    var calls = 0;
    final client = clientWith(MockClient((request) async {
      calls++;
      return http.Response('bad gateway', 502);
    }));

    await expectLater(
        client.put('/api/v1/client/nutrition-plan/items/x', body: {'g': 100}),
        throwsA(isA<AppException>()));
    expect(calls, 1);
  });
}
