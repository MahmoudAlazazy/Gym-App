import 'dart:convert';

import 'package:fit_club_coach/core/network/api_client.dart';
import 'package:fit_club_coach/core/network/token_store.dart';
import 'package:fit_club_coach/features/clients/data/api_clients_repository.dart';
import 'package:fit_club_coach/features/clients/domain/nutrition_targets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// Targets on the coach side: the detail carries the suggestion with its inputs,
/// and an approval sends the numbers the coach confirmed to the coach's route.
void main() {
  late List<http.Request> sent;

  ApiClientsRepository repo() {
    sent = [];
    return ApiClientsRepository(ApiClient(
      tokenStore: InMemoryTokenStore(),
      baseUrl: 'https://api.example.test',
      httpClient: MockClient((request) async {
        sent.add(request);
        http.Response ok(Object data) => http.Response(jsonEncode({'data': data}), 200,
            headers: {'content-type': 'application/json'});
        if (request.url.path == '/api/v1/coach/clients') {
          return ok({'items': <Object>[]});
        }
        if (request.url.path == '/api/v1/coach/clients/c1' && request.method == 'GET') {
          return ok({
            'client': {'id': 'c1', 'full_name': 'Mahmoud'},
            'nutrition_targets': [
              {
                'id': 't-old',
                'energy_kcal': 2100,
                'protein_g': 140,
                'carb_g': 220,
                'fat_g': 60,
                'fibre_g': null,
                'source': 'suggested',
                'approved_at': null,
                'effective_from': '2026-12-01',
                'created_at': '2026-12-01T09:00:00Z',
                'inputs': {'weight_kg': 80},
              },
              {
                'id': 't-new',
                'energy_kcal': 2400,
                'protein_g': 150,
                'carb_g': 260,
                'fat_g': 66,
                'fibre_g': 30,
                'source': 'suggested',
                'approved_at': null,
                'effective_from': '2026-12-14',
                'created_at': '2026-12-14T18:00:00Z',
                'inputs': {
                  'weight_kg': 88.5,
                  'goal': 'lose_weight',
                  'days_per_week': 3,
                  'height_cm': 178,
                  'age': 24,
                  'used_fallback_weight': false,
                },
              },
            ],
            'recent_assignments': <Object>[],
            'recent_meals': <Object>[],
          });
        }
        if (request.url.path == '/api/v1/coach/clients/c1/targets' && request.method == 'PUT') {
          return ok({'target': {'id': 't-approved'}});
        }
        return http.Response(jsonEncode({'error': 'unexpected ${request.url.path}'}), 404);
      }),
    ));
  }

  test('the detail offers the newest suggestion with the inputs behind it', () async {
    final detail = await repo().loadDetail('c1');

    expect(detail.targets.approved, isNull);
    final suggested = detail.targets.suggested;
    expect(suggested, isNotNull);
    expect(suggested!.id, 't-new');
    expect(suggested.energyKcal, 2400);
    expect(suggested.fibreG, 30);
    expect(suggested.isApproved, isFalse);
    expect(suggested.inputs?.goal, 'lose_weight');
    expect(suggested.inputs?.weightKg, 88.5);
    expect(suggested.inputs?.daysPerWeek, 3);
    expect(suggested.inputs?.heightCm, 178);
    expect(suggested.inputs?.age, 24);
  });

  test('approving sends the coach\'s numbers to the coach route, not the client one', () async {
    final api = repo();
    await api.approveTargets(
      'c1',
      const TargetNumbers(energyKcal: 2350, proteinG: 160, carbG: 240, fatG: 62, fibreG: 28),
    );

    final put = sent.singleWhere((request) => request.method == 'PUT');
    expect(put.url.path, '/api/v1/coach/clients/c1/targets');
    expect(jsonDecode(put.body), {
      'energy_kcal': 2350,
      'protein_g': 160,
      'carb_g': 240,
      'fat_g': 62,
      'fibre_g': 28,
    });
  });

  test('a suggestion the coach already answered is not offered again', () async {
    final targets = ClientTargets.from([
      CoachNutritionTarget(
        id: 'approved',
        energyKcal: 2300,
        proteinG: 150,
        carbG: 240,
        fatG: 62,
        source: 'coach',
        approvedAt: DateTime.utc(2026, 12, 14, 19),
        createdAt: DateTime.utc(2026, 12, 14, 19),
      ),
      CoachNutritionTarget(
        id: 'older-suggestion',
        energyKcal: 2400,
        proteinG: 150,
        carbG: 260,
        fatG: 66,
        source: 'suggested',
        createdAt: DateTime.utc(2026, 12, 14, 18),
      ),
    ]);

    expect(targets.approved?.id, 'approved');
    expect(targets.suggested, isNull);
    expect(targets.startingPoint?.id, 'approved');
  });
}
