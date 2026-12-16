import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/network/api_client.dart';
import 'package:gym_app/core/network/token_store.dart';
import 'package:gym_app/features/targets/data/datasources/api_targets_data_source.dart';
import 'package:gym_app/features/onboarding/domain/entities/goal_profile.dart';
import 'package:gym_app/features/targets/domain/entities/target_suggestion.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

final List<String> _sent = <String>[];

ApiTargetsDataSource _source() => ApiTargetsDataSource(ApiClient(
      tokenStore: InMemoryTokenStore(),
      baseUrl: 'https://api.example.test',
      httpClient: MockClient((request) async {
        http.Response ok(Object data) =>
            http.Response(jsonEncode({'data': data}), 200,
                headers: {'content-type': 'application/json'});
        if (request.url.path == '/api/v1/client/targets' &&
            request.method == 'GET') {
          return ok({
            'approved': {
              'id': 't1',
              'effective_from': '2026-12-01T00:00:00.000Z',
              'approved_at': '2026-12-02T00:00:00.000Z',
              'energy_kcal': '2200',
              'protein_g': '160',
              'carb_g': '220',
              'fat_g': '70',
              'source': 'coach',
            },
            'has_coach': true,
            'coach_name': 'Coach Sami',
            'waiting_for_coach': null,
            'can_set_own': false,
          });
        }
        if (request.url.path == '/api/v1/client/targets/accept' &&
            request.method == 'POST') {
          _sent.add(request.body);
          return ok({
            'target': {
              'id': 't3',
              'effective_from': '2026-12-16T00:00:00.000Z',
              'approved_at': '2026-12-16T00:00:00.000Z',
              'energy_kcal': '2450',
              'protein_g': '120',
              'carb_g': '340',
              'fat_g': '68',
              'source': 'client',
              'set_by_name': 'Mahmoud',
            },
          });
        }
        if (request.url.path == '/api/v1/client/targets' &&
            request.method == 'POST') {
          _sent.add(request.body);
          return ok({
            'target': {
              'id': 't2',
              'effective_from': '2026-12-14T00:00:00.000Z',
              'approved_at': null,
              'energy_kcal': '2400',
              'protein_g': '180',
              'carb_g': '240',
              'fat_g': '75',
              'source': 'client_suggestion',
            },
          });
        }
        return http.Response('{}', 404);
      }),
    ));

void main() {
  setUp(_sent.clear);

  test('the current target is the approved one, and the coach is named',
      () async {
    final view = await _source().current('u1');
    expect(view.hasCoach, isTrue);
    expect(view.coachName, 'Coach Sami');
    expect(view.target!.energyKcal, 2200);
    expect(view.target!.proteinG, 160);
    expect(view.target!.isApproved, isTrue);
    expect(view.waitingForCoach, isFalse);
  });

  test('with a coach and no target from him, the screen is told it is waiting',
      () async {
    final view = await ApiTargetsDataSource(ApiClient(
      tokenStore: InMemoryTokenStore(),
      baseUrl: 'https://api.example.test',
      httpClient: MockClient((request) async => http.Response(
          jsonEncode({
            'data': {
              'has_coach': true,
              'approved': null,
              'waiting_for_coach': null
            }
          }),
          200,
          headers: {'content-type': 'application/json'})),
    )).current('u1');
    expect(view.hasCoach, isTrue);
    expect(view.target, isNull);
    expect(view.waitingForCoach, isTrue);
  });

  test(
      'a suggestion is sent with the inputs the coach judges it by, and is not approved',
      () async {
    final suggestion = TargetSuggestion(
      energyKcal: 2400,
      proteinG: 180,
      carbG: 240,
      fatG: 75,
      inputs: const TargetInputs(
          weightKg: 88.5,
          goal: FitnessGoal.loseWeight,
          daysPerWeek: 3,
          heightCm: 178,
          age: 24),
    );
    final saved = await _source().suggest('u1', suggestion);
    final body = jsonDecode(_sent.single) as Map<String, dynamic>;
    expect(body['energy_kcal'], 2400);
    expect((body['inputs'] as Map)['weight_kg'], 88.5);
    expect((body['inputs'] as Map)['goal'], 'lose_weight');
    expect(body.containsKey('approved_at'), isFalse);
    expect(saved.isApproved, isFalse);
  });

  test('accepting posts the numbers on the screen and comes back approved',
      () async {
    final saved = await _source()
        .accept(energyKcal: 2450, proteinG: 120, carbG: 340, fatG: 68);
    final body = jsonDecode(_sent.single) as Map<String, dynamic>;
    expect(body['energy_kcal'], 2450);
    expect(body['fat_g'], 68);
    expect(saved.isApproved, isTrue);
    expect(saved.source, 'client');
    expect(saved.setByName, 'Mahmoud');
  });
}
