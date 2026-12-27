import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/network/api_cache.dart';
import 'package:gym_app/core/network/api_client.dart';
import 'package:gym_app/core/network/token_store.dart';
import 'package:gym_app/features/home/data/datasources/api_home_data_source.dart';
import 'package:gym_app/features/home/domain/entities/home_overview.dart';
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

  ApiHomeDataSource sourceWith({Map<String, Object?>? override}) {
    final payload = override ??
        {
          'client': {
            'full_name': 'Mahmoud Mohamed',
            'avatar_url': 'https://cdn/a.png',
            'weight_kg': 75
          },
          'coach_card': {
            'id': 'c1',
            'name': 'Coach Ali',
            'headline': 'Strength',
            'avatar_url': null
          },
          'week': {'completed_days': 3, 'streak_days': 2, 'target_days': 4},
          'today_workout': {
            'id': 'a1',
            'workout_id': 'w1',
            'title': 'Push day',
            'level': 'beginner',
            'duration_minutes': 45,
            'exercise_count': 6,
          },
          'logged_sets': [
            {
              'assignment_id': 'a1',
              'exercise_id': 'e1',
              'category': 'strength',
              'rpe': 7,
              'completed_at': '2026-12-14T16:00:00Z',
            },
            {
              'assignment_id': 'a1',
              'exercise_id': 'e2',
              'category': 'strength',
              'rpe': 8,
              'completed_at': '2026-12-14T16:40:00Z',
            },
          ],
        };
    final mock = MockClient((request) async {
      calls++;
      return http.Response(
        jsonEncode({
          'data': payload,
          'meta': {'request_id': 'r1'}
        }),
        200,
        headers: {'content-type': 'application/json'},
      );
    });
    final client = ApiClient(
        tokenStore: tokens, httpClient: mock, baseUrl: 'https://api.test');
    return ApiHomeDataSource(CachedApiClient(client));
  }

  test('maps the API home payload onto the screen value', () async {
    final source = sourceWith();

    final home = await source.load(today: DateTime(2026, 12, 14));

    expect(home.firstName, 'Mahmoud');
    expect(home.avatarUrl, 'https://cdn/a.png');
    expect(home.coach?.name, 'Coach Ali');
    expect(home.coach?.headline, 'Strength');
    expect(home.today?.workoutId, 'w1');
    expect(home.today?.title, 'Push day');
    expect(home.today?.exerciseCount, 6);
    expect(home.progress.completedDays, 3);
    expect(home.progress.targetDays, 4);
    expect(home.progress.streakDays, 2);
    expect(home.progress.fraction, closeTo(0.75, 0.001));
  });

  test('the active energy is still estimated in the app, from the logged sets',
      () async {
    final home = await sourceWith().load(today: DateTime(2026, 12, 14));

    // Two sets, forty minutes apart, at 75 kg: a real number, not null.
    expect(home.progress.caloriesKcal, isNotNull);
    expect(home.progress.caloriesKcal, greaterThan(0));
  });

  test('no logs means no invented calorie number', () async {
    final source = sourceWith(override: {
      'client': {'full_name': 'Mahmoud', 'avatar_url': null, 'weight_kg': 75},
      'coach_card': null,
      'week': {'completed_days': 0, 'streak_days': 0, 'target_days': null},
      'today_workout': null,
      'logged_sets': <Object?>[],
    });

    final home = await source.load(today: DateTime(2026, 12, 14));

    expect(home.progress.caloriesKcal, isNull);
    expect(home.progress.fraction, isNull);
    expect(home.coach, isNull);
    expect(home.today, isNull);
  });

  test('a second load inside the minute is answered from memory', () async {
    final source = sourceWith();

    final first = await source.load(today: DateTime(2026, 12, 14));
    final second = await source.load(today: DateTime(2026, 12, 14));

    expect(calls, 1);
    expect(second.progress.completedDays, first.progress.completedDays);
    expect(second.today?.title, 'Push day');
  });

  test('an empty body still gives a usable value instead of throwing',
      () async {
    final source = sourceWith(override: <String, Object?>{});

    final home = await source.load(today: DateTime(2026, 12, 14));

    expect(home.firstName, isNull);
    expect(home.today, isNull);
    expect(home.progress.completedDays, 0);
    expect(home, isA<HomeOverview>());
  });

  test('a weight the database stores as a decimal string still gives calories',
      () async {
    // The live API sends Postgres `numeric` columns as strings: weight_kg is
    // "82.0", not 82.0. A bare cast here used to throw and take the screen down.
    final source = sourceWith(override: {
      'client': {
        'full_name': 'Mahmoud',
        'avatar_url': null,
        'weight_kg': '82.0'
      },
      'coach_card': null,
      'week': {'completed_days': '1', 'streak_days': '1', 'target_days': '4'},
      'today_workout': null,
      'logged_sets': [
        {
          'assignment_id': 'a1',
          'exercise_id': 'e1',
          'category': 'strength',
          'rpe': '7',
          'completed_at': '2026-12-14T16:00:00Z',
        },
        {
          'assignment_id': 'a1',
          'exercise_id': 'e2',
          'category': 'strength',
          'rpe': '8',
          'completed_at': '2026-12-14T16:40:00Z',
        },
      ],
    });

    final home = await source.load(today: DateTime(2026, 12, 14));

    expect(home.progress.completedDays, 1);
    expect(home.progress.targetDays, 4);
    expect(home.progress.caloriesKcal, greaterThan(0));
  });
}
