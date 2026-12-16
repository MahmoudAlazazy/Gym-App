import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/error/app_exception.dart';
import 'package:gym_app/core/network/api_client.dart';
import 'package:gym_app/core/network/token_store.dart';
import 'package:gym_app/features/onboarding/data/datasources/api_goal_profile_data_source.dart';
import 'package:gym_app/features/onboarding/domain/entities/goal_profile.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// The questionnaire's first step, against the shape the live API really
/// answers with: Postgres `numeric` columns arrive as strings ("66.0"), and the
/// row carries no training days yet because that question comes later.
void main() {
  late InMemoryTokenStore tokens;
  late List<String> sent;

  setUp(() async {
    tokens = InMemoryTokenStore();
    await tokens.save(accessToken: 'a', refreshToken: 'r');
    sent = <String>[];
  });

  ApiGoalProfileDataSource sourceWith(Object? profile) {
    final mock = MockClient((request) async {
      if (request.method == 'POST') {
        sent.add(request.body);
        return http.Response(
          jsonEncode({
            'data': {
              'profile': profile,
              'suggested_target': null,
              'message': 'Saved.'
            },
            'meta': {'request_id': 'r1'},
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      }
      return http.Response(
          jsonEncode({
            'data': {'latest': profile, 'history': <Object?>[]}
          }),
          200,
          headers: {'content-type': 'application/json'});
    });
    final client = ApiClient(
        tokenStore: tokens, httpClient: mock, baseUrl: 'https://api.test');
    return ApiGoalProfileDataSource(client);
  }

  Map<String, Object?> row(
          {Object? days = 4,
          Object? weight = '66.0',
          Object? height = '167.0'}) =>
      {
        'id': 'g1',
        'client_id': 'c1',
        'goal': 'build_muscle',
        'weight_kg': weight,
        'height_cm': height,
        'age': 24,
        'days_per_week': days,
        'activity': 'moderate',
        'notes': null,
        'created_at': '2026-12-14T23:06:16.222Z',
        'injuries': <Object?>[],
        'place': null,
        'experience_level': null,
      };

  test(
      'the first step saves with the goal and the body numbers, days still to come',
      () async {
    final saved = await sourceWith(row(days: null)).save(const GoalAnswers(
      goal: FitnessGoal.buildMuscle,
      weightKg: 66,
      heightCm: 167,
      age: 24,
    ));

    expect(jsonDecode(sent.single), {
      'goal': 'build_muscle',
      'weight_kg': 66.0,
      'height_cm': 167.0,
      'age': 24,
    });
    expect(saved.answers.goal, FitnessGoal.buildMuscle);
    // The row comes back with decimals as strings; they are still numbers here.
    expect(saved.answers.weightKg, 66.0);
    expect(saved.answers.heightCm, 167.0);
    expect(saved.answers.age, 24);
    expect(saved.answers.daysPerWeek, isNull);
    expect(saved.isComplete, isFalse);
  });

  test('the finishing save carries the days and comes back complete', () async {
    final saved = await sourceWith(row()).save(const GoalAnswers(
      goal: FitnessGoal.buildMuscle,
      weightKg: 66,
      heightCm: 167,
      age: 24,
      daysPerWeek: 4,
      experience: ExperienceLevel.intermediate,
      environment: TrainingEnvironment.gym,
      injuries: 'left knee',
    ));

    final body = jsonDecode(sent.single) as Map<String, dynamic>;
    expect(body['days_per_week'], 4);
    expect(body['experience_level'], 'intermediate');
    expect(body['place'], 'gym');
    expect(body['injuries'], ['left knee']);
    expect(saved.answers.daysPerWeek, 4);
    expect(saved.isComplete, isTrue);
  });

  test('a save with no goal is refused before it leaves the app', () async {
    expect(
      () => sourceWith(row()).save(const GoalAnswers(weightKg: 66)),
      throwsA(isA<AppException>()),
    );
    expect(sent, isEmpty);
  });

  test('the stored profile loads back with the strings read as numbers',
      () async {
    final loaded = await sourceWith(row()).load();

    expect(loaded, isNotNull);
    expect(loaded!.answers.weightKg, 66.0);
    expect(loaded.answers.heightCm, 167.0);
    expect(loaded.answers.daysPerWeek, 4);
    expect(loaded.answers.goal, FitnessGoal.buildMuscle);
  });
}
