import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/network/api_cache.dart';
import 'package:gym_app/core/network/api_client.dart';
import 'package:gym_app/core/network/token_store.dart';
import 'package:gym_app/features/catalogue/data/datasources/api_catalogue_data_source.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

Map<String, Object?> _row(String id, String name) => {
      'id': id,
      'name': name,
      'body_part': 'chest',
      'equipment': 'barbell',
      'target_muscle': 'pectorals',
      'secondary_muscles': ['triceps'],
      'category': 'strength',
    };

void main() {
  late InMemoryTokenStore tokens;
  late List<Uri> calls;

  setUp(() async {
    tokens = InMemoryTokenStore();
    await tokens.save(accessToken: 'a', refreshToken: 'r');
    calls = <Uri>[];
  });

  ApiCatalogueDataSource sourceWith(Duration delay) {
    final mock = MockClient((request) async {
      calls.add(request.url);
      await Future<void>.delayed(delay);
      return http.Response(
        jsonEncode({
          'data': {
            'items': [
              _row('0001', 'barbell bench press'),
              _row('0002', 'cable fly')
            ],
            'total': 2,
            'limit': 50,
            'page': 1,
            'has_more': false,
          },
          'meta': {'request_id': 'r1'},
        }),
        200,
        headers: {'content-type': 'application/json'},
      );
    });
    final client = ApiClient(
        tokenStore: tokens, httpClient: mock, baseUrl: 'https://api.test');
    return ApiCatalogueDataSource(CachedApiClient(client));
  }

  test('maps the API rows onto the app entity', () async {
    final source = sourceWith(Duration.zero);

    final list = await source.browse(query: 'bench');

    expect(list.length, 2);
    expect(list.first.id, '0001');
    expect(list.first.name, 'barbell bench press');
    expect(list.first.bodyPart, 'chest');
    expect(list.first.targetMuscle, 'pectorals');
    expect(list.first.muscleWords, ['pectorals', 'triceps']);
    expect(calls.single.path, '/api/v1/catalogue/exercises');
    expect(calls.single.queryParameters['q'], 'bench');
  });

  test('the second browse is served from memory and is measurably faster',
      () async {
    final source = sourceWith(const Duration(milliseconds: 60));

    final cold = Stopwatch()..start();
    final first = await source.browse();
    cold.stop();

    final warm = Stopwatch()..start();
    final second = await source.browse();
    warm.stop();

    expect(calls.length, 1, reason: 'the cache answered, so no second request');
    expect(second.length, first.length);
    expect(cold.elapsedMilliseconds, greaterThanOrEqualTo(50));
    expect(warm.elapsedMilliseconds, lessThan(5));
  });

  test('the filter values come from the catalogue, in sorted order', () async {
    final mock = MockClient((request) async {
      calls.add(request.url);
      return http.Response(
        jsonEncode({
          'data': {
            'body_parts': [
              {'value': 'upper legs', 'label_ar': 'x', 'count': 40},
              {'value': 'chest', 'label_ar': 'y', 'count': 60},
            ],
            'equipment': [
              {'value': 'barbell', 'label_ar': 'z', 'count': 30},
              {'value': 'dumbbell', 'label_ar': 'w', 'count': 22},
            ],
            'target_muscles': [
              {'value': 'pectorals', 'label_ar': 'v', 'count': 18},
            ],
          },
          'meta': {'request_id': 'r2'},
        }),
        200,
        headers: {'content-type': 'application/json'},
      );
    });
    final client = ApiClient(
        tokenStore: tokens, httpClient: mock, baseUrl: 'https://api.test');
    final source = ApiCatalogueDataSource(CachedApiClient(client));

    final filters = await source.filters();

    expect(filters.bodyParts, ['chest', 'upper legs']);
    expect(filters.equipment, ['barbell', 'dumbbell']);
    expect(filters.targetMuscles, ['pectorals']);
    expect(filters.isEmpty, isFalse);
    expect(calls.single.path, '/api/v1/catalogue/meta');
  });

  test('a different filter is a different read', () async {
    final source = sourceWith(Duration.zero);

    await source.browse(bodyPart: 'chest');
    await source.browse(bodyPart: 'back');
    await source.browse(bodyPart: 'chest');

    expect(calls.length, 2);
  });
}
