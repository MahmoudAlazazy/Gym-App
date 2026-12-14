import 'dart:convert';

import 'package:fit_club_coach/core/network/api_client.dart';
import 'package:fit_club_coach/core/network/token_store.dart';
import 'package:fit_club_coach/features/meals/data/api_meals_repository.dart';
import 'package:fit_club_coach/features/meals/domain/coach_meal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

final List<String> _sent = <String>[];

ApiMealsRepository _repo() => ApiMealsRepository(ApiClient(
      tokenStore: InMemoryTokenStore(),
      baseUrl: 'https://api.example.test',
      httpClient: MockClient((request) async {
        http.Response ok(Object data) => http.Response(jsonEncode({'data': data}), 200,
            headers: {'content-type': 'application/json'});
        final path = request.url.path;
        if (path == '/api/v1/coach/meals' && request.method == 'GET') {
          return ok({
            'items': [
              {
                'id': 'm1',
                'name': 'Chicken and rice',
                'name_ar': 'فراخ ورز',
                'kcal': '520.0',
                'protein_g': '42.0',
                'carbs_g': null,
                'fat_g': null,
                'photo_url': null,
                'created_at': '2026-12-14T18:39:02.542Z',
              },
            ],
          });
        }
        if (path == '/api/v1/catalogue/foods') {
          return ok({
            'items': [
              {'id': 'f1', 'name': 'Rice', 'name_ar': null, 'kcal': '130', 'protein_g': '2.7', 'carbs_g': '28', 'fat_g': '0.3'},
            ],
          });
        }
        if (path == '/api/v1/coach/meals' && request.method == 'POST') {
          _sent.add(request.body);
          return ok({'meal': {'id': 'm2'}});
        }
        if (path == '/api/v1/coach/meals/m2' && request.method == 'PATCH') {
          _sent.add(request.body);
          return ok({'meal': {'id': 'm2'}});
        }
        if (path == '/api/v1/coach/meals/m2' && request.method == 'DELETE') {
          _sent.add('delete m2');
          return ok({'deleted': true});
        }
        return http.Response('{}', 404);
      }),
    ));

void main() {
  setUp(_sent.clear);

  test('the library reads the API rows, numbers as strings included', () async {
    final meals = await _repo().loadMeals();
    expect(meals.single.id, 'm1');
    expect(meals.single.kcal, 520);
    expect(meals.single.proteinG, 42);
    expect(meals.single.carbsG, isNull);
    expect(meals.single.displayName(true), 'فراخ ورز');
  });

  test('the search box is the API q filter', () async {
    final foods = await _repo().searchCatalogue('ri');
    expect(foods.single.nameEn, 'Rice');
    expect(foods.single.kcal, 130);
  });

  test('creating posts the meal, and editing patches it', () async {
    final repo = _repo();
    expect(await repo.saveMeal(const CoachMealDraft(nameEn: 'Oats', kcal: 380)), 'm2');
    expect(jsonDecode(_sent.first)['name'], 'Oats');
    expect(jsonDecode(_sent.first)['kcal'], 380);
    expect(await repo.saveMeal(const CoachMealDraft(id: 'm2', nameEn: 'Oats', nameAr: 'شوفان', kcal: 400)), 'm2');
    expect(jsonDecode(_sent.last)['name_ar'], 'شوفان');
  });

  test('deleting removes the meal by id', () async {
    await _repo().deleteMeal('m2');
    expect(_sent.single, 'delete m2');
  });
}
