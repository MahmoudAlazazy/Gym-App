import 'dart:convert';

import 'package:fit_club_coach/core/network/api_client.dart';
import 'package:fit_club_coach/core/network/token_store.dart';
import 'package:fit_club_coach/features/home/data/api_home_source.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test('every number on the dashboard is what the server counted', () async {
    final source = ApiHomeSource(ApiClient(
      tokenStore: InMemoryTokenStore(),
      baseUrl: 'https://api.example.test',
      httpClient: MockClient((_) async => http.Response(
            jsonEncode({
              'data': {
                'clients': {'active': 4},
                'pending_subscriptions': 1,
                'unread_messages': 7,
                'meals_in_library': 12,
                'form_checks_waiting': 2,
                'today_sessions': [
                  {
                    'id': 's1',
                    'client_id': 'c1',
                    'client_name': 'Mahmoud',
                    'title': 'Push day',
                    'starts_at': '2026-12-14T17:00:00Z',
                    'status': 'scheduled',
                    'program_id': null,
                    'program_title': null,
                  },
                ],
                'next_session': {
                  'id': 's2',
                  'client_id': 'c1',
                  'client_name': 'Mahmoud',
                  'title': 'Pull day',
                  'starts_at': '2026-12-15T17:00:00Z',
                  'status': 'scheduled',
                },
              },
            }),
            200,
            headers: {'content-type': 'application/json'},
          )),
    ));

    final snapshot = await source.load();

    expect(snapshot.activeClients, 4);
    expect(snapshot.unreadMessages, 7);
    expect(snapshot.mealsInLibrary, 12);
    expect(snapshot.sessionsToday, 1);
    expect(snapshot.today.single.title, 'Push day');
    expect(snapshot.next?.title, 'Pull day');
  });

  test('no upcoming session is null, not an invented one', () async {
    final source = ApiHomeSource(ApiClient(
      tokenStore: InMemoryTokenStore(),
      baseUrl: 'https://api.example.test',
      httpClient: MockClient((_) async => http.Response(
            jsonEncode({'data': {'clients': {'active': 0}, 'next_session': null, 'today_sessions': []}}),
            200,
            headers: {'content-type': 'application/json'},
          )),
    ));
    expect((await source.load()).next, isNull);
  });
}
