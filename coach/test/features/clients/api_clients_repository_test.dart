import 'dart:convert';

import 'package:fit_club_coach/core/network/api_client.dart';
import 'package:fit_club_coach/core/network/token_store.dart';
import 'package:fit_club_coach/features/clients/data/api_clients_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import '../../support/frozen_clock.dart';

ApiClientsRepository _repo() => ApiClientsRepository(ApiClient(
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
                'email': 'c1@example.test',
                'full_name': 'Mahmoud',
                'phone': '+2010',
                'avatar_url': null,
                'subscription_status': 'active',
                'plan_name': 'Monthly coaching',
                'joined_on': '2026-12-01T10:00:00Z',
                'sessions_this_week': 2,
                'last_trained_on': '2026-12-13T10:00:00Z',
                'last_message': 'Welcome aboard',
                'last_message_at': '2026-12-14T18:10:32Z',
                'unread_messages': 1,
                'program_title': 'Lean start',
                'program_weeks': 4,
                'program_started_at': '2026-12-07T10:00:00Z',
                'next_session_on': '2026-12-16T17:00:00Z',
                'next_session_title': 'Push day',
                'goal': 'lose_weight',
                'weight_kg': '88.5',
                'height_cm': '178',
                'age': 24,
                'experience_level': 'beginner',
                'days_per_week': 3,
                'place': 'gym',
                'answers_at': '2026-12-02T10:00:00Z',
              },
            ],
          });
        }
        if (request.url.path == '/api/v1/coach/clients/c1') {
          return ok({
            'client': {'id': 'c1', 'full_name': 'Mahmoud'},
            'recent_assignments': [
              {'id': 'a1', 'scheduled_for': '2026-12-16T17:00:00Z', 'status': 'scheduled', 'program_id': 'p1', 'title': 'Push day', 'program_title': 'Lean start', 'sent': false},
              {'id': 'a2', 'scheduled_for': '2026-12-10T17:00:00Z', 'status': 'done', 'program_id': 'p1', 'title': 'Pull day', 'program_title': 'Lean start', 'sent': true},
            ],
            'recent_meals': [
              {'id': 'e1', 'meal_slot': 'lunch', 'eaten_on': '2026-12-14T00:00:00Z', 'note': 'Rice and chicken', 'energy_kcal': 640, 'photo_url': 'https://cdn.test/e1.jpg', 'library_meal_name': 'Chicken and rice'},
            ],
          });
        }
        return http.Response('{}', 404);
      }),
    ));

void main() {
  // The page splits its assignments against the day it is read on, so the
  // moment is pinned: 16 December is ahead of it and 10 December is behind it.
  freezeClock(DateTime(2026, 12, 14, 9));
  test('the roster carries the plan, the programme, the week and the answers', () async {
    final clients = await _repo().loadClients();
    final c = clients.single;
    expect(c.name, 'Mahmoud');
    expect(c.planName, 'Monthly coaching');
    expect(c.programTitle, 'Lean start');
    expect(c.programWeeks, 4);
    expect(c.programWeek, inInclusiveRange(1, 4));
    expect(c.sessionsThisWeek, 2);
    expect(c.unreadMessages, 1);
    expect(c.lastMessage, 'Welcome aboard');
    expect(c.nextSessionTitle, 'Push day');
    expect(c.answers!.goal, 'lose_weight');
    expect(c.answers!.weightKg, 88.5);
    expect(c.answers!.environment, 'gym');
    expect(c.answers!.completed, isTrue);
  });

  test('one client page splits assignments into upcoming and done', () async {
    final detail = await _repo().loadDetail('c1');
    expect(detail.client.name, 'Mahmoud');
    expect(detail.upcoming.single.title, 'Push day');
    expect(detail.upcoming.single.programTitle, 'Lean start');
    expect(detail.recentDone.single.title, 'Pull day');
    expect(detail.recentDone.single.sent, isTrue);
    expect(detail.recentMeals.single.calories, 640);
    expect(detail.recentMeals.single.libraryMealName, 'Chicken and rice');
  });
}
