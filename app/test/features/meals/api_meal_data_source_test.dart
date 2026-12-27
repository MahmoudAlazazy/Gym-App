import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/network/api_client.dart';
import 'package:gym_app/core/network/token_store.dart';
import 'package:gym_app/features/meals/data/datasources/api_meal_data_source.dart';
import 'package:gym_app/features/meals/domain/entities/meal_entry.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

final List<String> _sent = <String>[];

ApiMealDataSource _source() => ApiMealDataSource(ApiClient(
      tokenStore: InMemoryTokenStore(),
      baseUrl: 'https://api.example.test',
      httpClient: MockClient((request) async {
        http.Response ok(Object data) =>
            http.Response(jsonEncode({'data': data}), 200,
                headers: {'content-type': 'application/json'});
        if (request.url.path == '/api/v1/client/meals' &&
            request.method == 'GET') {
          return ok({
            'items': [
              {
                'id': 'm2',
                'eaten_on': '2026-12-14T00:00:00.000Z',
                'meal_slot': 'lunch',
                'name': 'Chicken and rice',
                'amount': '200',
                'unit': 'g',
                'grams': '200',
                'energy_kcal': '640',
                'protein_g': '42',
                'carb_g': '60',
                'fat_g': '12',
                'fibre_g': null,
                'food_id': null,
                'photo_url': 'https://cdn.test/m2.jpg',
                'brand': 'Home',
                'is_estimate': false,
                'note': 'Post workout',
              },
              {
                'id': 'm1',
                'eaten_on': '2026-12-14T00:00:00.000Z',
                'meal_slot': 'breakfast',
                'name': 'Oats',
                'amount': null,
                'unit': null,
                'grams': '80',
                'energy_kcal': '300',
                'protein_g': null,
                'carb_g': null,
                'fat_g': null,
                'is_estimate': true,
                'note': null,
              },
            ],
            'totals': {'kcal': 940, 'protein_g': 42, 'carb_g': 60, 'fat_g': 12},
          });
        }
        if (request.url.path == '/api/v1/client/meals' &&
            request.method == 'POST') {
          _sent.add(request.body);
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          return ok({
            'entry': {
              'id': 'm3',
              'eaten_on': '2026-12-14T00:00:00.000Z',
              'meal_slot': body['meal_slot'] ?? 'lunch',
              'name': body['name'],
              'amount': body['amount'],
              'unit': body['unit'],
              'energy_kcal': body['energy_kcal'],
              'is_estimate': body['is_estimate'] ?? false,
            },
          });
        }
        if (request.url.path == '/api/v1/client/meals/m2' &&
            request.method == 'DELETE') {
          _sent.add('delete m2');
          return ok({'status': 'deleted'});
        }
        if (request.url.path == '/api/v1/client/targets') {
          return ok({
            'approved': {
              'effective_from': '2026-12-01T00:00:00.000Z',
              'energy_kcal': '2200',
              'protein_g': '160',
              'carb_g': '220',
              'fat_g': '70',
              'fibre_g': '30',
            },
            'waiting_for_coach': null,
          });
        }
        return http.Response('{}', 404);
      }),
    ));

void main() {
  setUp(_sent.clear);

  test('a day comes back in meal order, with the portion the client typed',
      () async {
    final entries = await _source().entriesForDay(DateTime(2026, 12, 14));
    expect(entries.map((e) => e.id), ['m1', 'm2']);
    final lunch = entries.last;
    expect(lunch.slot, MealSlot.lunch);
    expect(lunch.amount, 200);
    expect(lunch.unit, 'g');
    expect(lunch.energyKcal, 640);
    expect(lunch.photoId, 'https://cdn.test/m2.jpg');
    expect(lunch.note, 'Post workout');
  });

  test(
      'a row logged before the portion fields existed shows its grams, not a zero',
      () async {
    final entries = await _source().entriesForDay(DateTime(2026, 12, 14));
    final oats = entries.first;
    expect(oats.amount, 80);
    expect(oats.unit, 'g');
    expect(oats.isEstimate, isTrue);
  });

  test(
      'logging a meal sends the numbers it was logged with, nothing computed here',
      () async {
    final saved = await _source().logEntry(MealEntry(
      id: '',
      eatenOn: DateTime(2026, 12, 14),
      slot: MealSlot.dinner,
      name: 'Lentil soup',
      amount: 1,
      unit: 'bowl',
      energyKcal: 320,
      proteinG: 18,
      carbG: 40,
      fatG: 8,
      isEstimate: true,
      note: 'Home made',
    ));
    final body = jsonDecode(_sent.single) as Map<String, dynamic>;
    expect(body['name'], 'Lentil soup');
    expect(body['amount'], 1);
    expect(body['unit'], 'bowl');
    expect(body['is_estimate'], isTrue);
    expect(body['energy_kcal'], 320);
    expect(saved.id, 'm3');
  });

  test('deleting removes the entry by id', () async {
    await _source().deleteEntry('m2');
    expect(_sent.single, 'delete m2');
  });

  test('the target the screen shows is the coach-approved one', () async {
    final target = await _source().currentTarget();
    expect(target!.energyKcal, 2200);
    expect(target.proteinG, 160);
    // Fibre is not on the entity: the targets screen never shows it, and one
    // class for one row is the point of F-14.
    expect(target.isApproved, isTrue);
    expect(target.source, 'coach');
  });
}
