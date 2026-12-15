import 'dart:convert';

import 'package:fit_club_coach/core/network/api_client.dart';
import 'package:fit_club_coach/core/network/token_store.dart';
import 'package:fit_club_coach/features/clients/data/api_clients_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// The questionnaire keeps injuries as a list. Reading it as a string threw on
/// every client who had answered, which took the whole roster down.
ApiClientsRepository _repo(List<dynamic> injuries) => ApiClientsRepository(ApiClient(
      tokenStore: InMemoryTokenStore(),
      baseUrl: 'https://api.example.test',
      httpClient: MockClient((request) async {
        http.Response ok(Object data) => http.Response(jsonEncode({'data': data}), 200,
            headers: {'content-type': 'application/json'});
        if (request.url.path == '/api/v1/coach/clients') {
          return ok({
            'items': [
              {
                'id': 'c1',
                'full_name': 'Mahmoud',
                'plan_name': 'Monthly',
                'sessions_this_week': 2,
                'goal': 'lose_weight',
                'weight_kg': '88.5',
                'height_cm': '178',
                'age': 24,
                'experience_level': 'beginner',
                'days_per_week': 3,
                'place': 'gym',
                'injuries': injuries,
                'answers_at': '2026-12-02T10:00:00Z',
              },
            ],
          });
        }
        return http.Response('{"error":{"code":"not_found","message":"no"}}', 404);
      }),
    ));

void main() {
  test('injuries arrive as a list and read as one line', () async {
    final clients = await _repo(['Knee', 'Shoulder']).loadClients();
    expect(clients.single.answers?.injuries, 'Knee, Shoulder');
  });

  test('an empty list is nothing reported, not an empty sentence', () async {
    final clients = await _repo(const []).loadClients();
    expect(clients.single.answers?.injuries, isNull);
  });
}
