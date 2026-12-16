import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/network/api_client.dart';
import 'package:gym_app/core/network/token_store.dart';
import 'package:gym_app/features/progress/data/datasources/api_progress_data_source.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

ApiProgressDataSource _source() => ApiProgressDataSource(ApiClient(
      tokenStore: InMemoryTokenStore(),
      baseUrl: 'https://api.example.test',
      httpClient: MockClient((request) async {
        if (request.url.path == '/api/v1/client/progress') {
          return http.Response(
            jsonEncode({
              'data': {
                'workouts': {'done': 3, 'skipped': 0, 'total': 4},
                'sets': {'sets': 42, 'reps': 340, 'volume_kg': 5200.5},
                'meals': {'entries': 12, 'avg_kcal': 1800},
                'weight_history': <Map<String, Object?>>[],
                'sessions': <Map<String, Object?>>[
                  {
                    'title': 'Push day',
                    'day': '2026-12-14T00:00:00.000Z',
                    'sets': 12,
                    'volume_kg': 2400.0
                  },
                  {
                    'title': 'Pull day',
                    'day': '2026-12-12T00:00:00.000Z',
                    'sets': 10,
                    'volume_kg': 1800.5
                  },
                ],
                'week_sets': [0, 4, 0, 0, 10, 0, 12],
              },
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        return http.Response('{}', 404);
      }),
    ));

void main() {
  test('the summary is the sessions the server grouped, not a total re-divided',
      () async {
    final summary = await _source().load();
    expect(summary.sessions.length, 2);
    expect(summary.sessions.first.title, 'Push day');
    expect(summary.sessions.first.completedAt, DateTime(2026, 12, 14));
    expect(summary.totalSets, 22);
    expect(summary.totalVolumeKg, 4200.5);
  });

  test('the seven bars come back oldest first, as the chart draws them',
      () async {
    final summary = await _source().load();
    expect(summary.weekSets, [0, 4, 0, 0, 10, 0, 12]);
    expect(summary.isEmpty, isFalse);
  });
}
