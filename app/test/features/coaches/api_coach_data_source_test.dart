import 'dart:convert';

import 'package:gym_app/core/network/api_client.dart';
import 'package:gym_app/core/network/token_store.dart';
import 'package:gym_app/features/coaches/data/datasources/api_coach_data_source.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

ApiCoachDataSource _source() => ApiCoachDataSource(ApiClient(
      tokenStore: InMemoryTokenStore(),
      baseUrl: 'https://api.example.test',
      httpClient: MockClient((request) async {
        http.Response ok(Object data) =>
            http.Response(jsonEncode({'data': data}), 200,
                headers: {'content-type': 'application/json'});
        if (request.url.path == '/api/v1/client/coaches') {
          return ok({
            'items': [
              {
                'id': 'c1',
                'full_name': 'Coach Ahmed',
                'headline': 'Strength for beginners',
                'specialty': 'strength',
                'city': 'Sohag',
                'years_experience': 6,
                'rating': '4.8',
                'reviews_count': 12,
                'clients_count': 9,
                'cover_url': null,
                'avatar_url': 'https://cdn.test/a.jpg',
                'from_price_cents': 50000,
              },
            ],
            'page': 1,
            'limit': 20,
            'total': 1,
            'has_more': false,
          });
        }
        if (request.url.path == '/api/v1/client/coaches/c1') {
          return ok({
            'coach': {
              'id': 'c1',
              'full_name': 'Coach Ahmed',
              'headline': 'Strength',
              'rating': 4.8
            },
            'plans': [
              {'id': 'p1', 'name': 'Monthly', 'price_cents': 50000},
              {'id': 'p2', 'name': 'Quarterly', 'price_cents': 135000},
            ],
          });
        }
        return http.Response('{}', 404);
      }),
    ));

void main() {
  test('the directory carries the coach card fields, price in minor units',
      () async {
    final coaches = await _source().listed(limit: 20);
    final coach = coaches.single;
    expect(coach.id, 'c1');
    expect(coach.displayName, 'Coach Ahmed');
    expect(coach.headline, 'Strength for beginners');
    expect(coach.yearsExperience, 6);
    expect(coach.rating, 4.8);
    expect(coach.reviewsCount, 12);
    expect(coach.priceMinor, 50000);
    expect(coach.coverUrl, 'https://cdn.test/a.jpg');
  });

  test('one coach shows the cheapest plan he actually sells', () async {
    final coach = await _source().byId('c1');
    expect(coach!.displayName, 'Coach Ahmed');
    expect(coach.priceMinor, 50000);
  });

  test(
      'a coach that is not in the directory comes back as nothing, not an invented card',
      () async {
    expect(await _source().byId('missing'), isNull);
  });
}
