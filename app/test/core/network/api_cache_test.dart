import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/network/api_cache.dart';
import 'package:gym_app/core/network/api_client.dart';
import 'package:gym_app/core/network/token_store.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// A server that takes [delay] to answer, so a cache hit and a network call can
/// be told apart by the clock and not only by the call count.
MockClient slowServer(Duration delay, List<String> calls) =>
    MockClient((request) async {
      calls.add(request.url.path);
      await Future<void>.delayed(delay);
      return http.Response(
        jsonEncode({
          'data': {'path': request.url.path, 'n': calls.length},
          'meta': {'request_id': 'r${calls.length}'},
        }),
        200,
        headers: {'content-type': 'application/json'},
      );
    });

void main() {
  late InMemoryTokenStore tokens;
  late List<String> calls;

  setUp(() async {
    tokens = InMemoryTokenStore();
    await tokens.save(accessToken: 'a', refreshToken: 'r');
    calls = <String>[];
  });

  CachedApiClient clientWith(MockClient mock, {ApiCache? cache}) =>
      CachedApiClient(
        ApiClient(
            tokenStore: tokens, httpClient: mock, baseUrl: 'https://api.test'),
        cache: cache,
      );

  test('the second read of the same path never touches the network', () async {
    final client =
        clientWith(slowServer(const Duration(milliseconds: 60), calls));

    final cold = Stopwatch()..start();
    final first = await client.get('/api/v1/client/programme');
    cold.stop();

    final warm = Stopwatch()..start();
    final second = await client.get('/api/v1/client/programme');
    warm.stop();

    expect(calls, ['/api/v1/client/programme']);
    expect(second, first);
    expect(cold.elapsedMilliseconds, greaterThanOrEqualTo(50));
    expect(warm.elapsedMilliseconds, lessThan(5));
    // The measured saving, not an assertion about how fast machines are.
    expect(cold.elapsedMilliseconds, greaterThan(warm.elapsedMilliseconds));
  });

  test('different query values are different entries', () async {
    final client = clientWith(slowServer(Duration.zero, calls));

    await client.get('/api/v1/catalogue/exercises', query: {'q': 'bench'});
    await client.get('/api/v1/catalogue/exercises', query: {'q': 'squat'});
    await client.get('/api/v1/catalogue/exercises', query: {'q': 'bench'});

    expect(calls.length, 2);
  });

  test('a stale entry is fetched again', () async {
    final client = clientWith(slowServer(Duration.zero, calls));

    await client.get('/api/v1/coach/clients',
        ttl: const Duration(milliseconds: 30));
    await Future<void>.delayed(const Duration(milliseconds: 60));
    await client.get('/api/v1/coach/clients',
        ttl: const Duration(milliseconds: 30));

    expect(calls.length, 2);
  });

  test('forceRefresh goes to the network even when the cache is warm',
      () async {
    final client = clientWith(slowServer(Duration.zero, calls));

    await client.get('/api/v1/client/meals');
    await client.get('/api/v1/client/meals', forceRefresh: true);

    expect(calls.length, 2);
  });

  test(
      'a write drops the reads it affects, so the screen cannot show the old state',
      () async {
    final client = clientWith(slowServer(Duration.zero, calls));

    await client.get('/api/v1/client/meals');
    await client.post(
      '/api/v1/client/meals',
      body: {'name': 'oats'},
      invalidates: const ['/api/v1/client/meals'],
    );
    await client.get('/api/v1/client/meals');

    expect(calls, [
      '/api/v1/client/meals',
      '/api/v1/client/meals',
      '/api/v1/client/meals'
    ]);
  });

  test('getThenRefresh paints the cached copy first and refreshes behind it',
      () async {
    final client =
        clientWith(slowServer(const Duration(milliseconds: 40), calls));

    final first = await client.getThenRefresh('/api/v1/client/programme');
    expect(calls.length, 1);

    Object? refreshed;
    final watch = Stopwatch()..start();
    final painted = await client.getThenRefresh(
      '/api/v1/client/programme',
      onRefreshed: (data) => refreshed = data,
    );
    watch.stop();

    // The screen got the old copy immediately, without waiting for the server.
    expect(painted, first);
    expect(watch.elapsedMilliseconds, lessThan(20));

    await Future<void>.delayed(const Duration(milliseconds: 120));
    expect(calls.length, 2);
    expect(refreshed, isNotNull);
  });

  test('the cache stays bounded', () async {
    final cache = ApiCache(maxEntries: 3);
    final client = clientWith(slowServer(Duration.zero, calls), cache: cache);

    for (var i = 0; i < 6; i++) {
      await client.get('/api/v1/client/path$i');
    }

    expect(cache.size, 3);
  });
}
