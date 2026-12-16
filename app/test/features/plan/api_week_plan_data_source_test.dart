import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/network/api_cache.dart';
import 'package:gym_app/core/network/api_client.dart';
import 'package:gym_app/core/network/token_store.dart';
import 'package:gym_app/features/plan/data/datasources/api_week_plan_data_source.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  late InMemoryTokenStore tokens;
  late int calls;

  setUp(() async {
    tokens = InMemoryTokenStore();
    await tokens.save(accessToken: 'a', refreshToken: 'r');
    calls = 0;
  });

  ApiWeekPlanDataSource sourceWith(
      {Object? program = const {
        'id': 'p1',
        'title': 'Hypertrophy 4 weeks',
        'weeks': 4,
        'coach_name': 'Coach Ali',
      }}) {
    final mock = MockClient((request) async {
      calls++;
      return http.Response(
        jsonEncode({
          'data': {
            'program': program,
            'week_index': 2,
            'days': [
              {
                'id': 'd1',
                'day_of_week': 1,
                'label': 'Push',
                'workout_id': 'w1',
                'workout_title': 'Push day',
                'duration_minutes': 45,
                'exercise_count': 6,
                'assignment_id': 'a1',
                'assignment_status': 'done',
              },
              {
                'id': 'd2',
                'day_of_week': 4,
                'label': 'Rest',
                'workout_id': null,
                'workout_title': null,
                'duration_minutes': null,
                'exercise_count': 0,
                'assignment_id': null,
                'assignment_status': null,
              },
            ],
          },
          'meta': {'request_id': 'r1'},
        }),
        200,
        headers: {'content-type': 'application/json'},
      );
    });
    final client = ApiClient(
        tokenStore: tokens, httpClient: mock, baseUrl: 'https://api.test');
    return ApiWeekPlanDataSource(CachedApiClient(client));
  }

  test('maps the shaped payload onto the week the screen draws', () async {
    final plan = await sourceWith().current(today: DateTime(2026, 12, 16));

    expect(plan, isNotNull);
    expect(plan!.weekIndex, 2);
    expect(plan.weeks, 4);
    expect(plan.coachName, 'Coach Ali');
    expect(plan.programTitle, 'Hypertrophy 4 weeks');
    expect(plan.sessions.length, 2);

    // 16 December 2026 is a Wednesday, so Monday of that week is the 14th.
    final monday = DateTime(2026, 12, 14);
    expect(plan.sessions.first.date, monday);
    expect(plan.sessions.first.title, 'Push day');
    expect(plan.sessions.first.exerciseCount, 6);
    expect(plan.sessions.first.done, isTrue);
    expect(plan.sessions.last.date, monday.add(const Duration(days: 3)));
    expect(plan.sessions.last.isRestDay, isTrue);
    expect(plan.on(monday).length, 1);
    expect(plan.nextUp, isNull, reason: 'the only workout day is already done');
  });

  test('no programme means null, not an empty week', () async {
    final plan =
        await sourceWith(program: null).current(today: DateTime(2026, 12, 16));
    expect(plan, isNull);
  });

  test('a second read inside five minutes comes from memory', () async {
    final source = sourceWith();
    await source.current(today: DateTime(2026, 12, 16));
    await source.current(today: DateTime(2026, 12, 16));
    expect(calls, 1);
  });
}
