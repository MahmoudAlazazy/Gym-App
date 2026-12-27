import 'dart:convert';

import 'package:fit_club_coach/core/network/api_client.dart';
import 'package:fit_club_coach/core/network/token_store.dart';
import 'package:fit_club_coach/features/sessions/data/api_assignments_repository.dart';
import 'package:fit_club_coach/features/sessions/data/api_sessions_repository.dart';
import 'package:fit_club_coach/features/sessions/domain/coach_session.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

final List<String> _sent = <String>[];

/// The API stores a plain day, and "sent" is "the day has arrived". The fixture
/// days are counted from today so this file cannot start failing the morning
/// the calendar reaches a date somebody typed once.
final DateTime _today = DateTime.now();
DateTime _dayFromToday(int offset) =>
    DateTime(_today.year, _today.month, _today.day + offset);

ApiClient _client() => ApiClient(
      tokenStore: InMemoryTokenStore(),
      baseUrl: 'https://api.example.test',
      httpClient: MockClient((request) async {
        http.Response ok(Object data) => http.Response(jsonEncode({'data': data}), 200,
            headers: {'content-type': 'application/json'});
        final path = request.url.path;
        if (path == '/api/v1/coach/workouts' && request.method == 'GET') {
          return ok({
            'items': [
              {
                'id': 'w1',
                'title': 'Push day',
                'description': 'Chest and shoulders',
                'level': 'beginner',
                'duration_minutes': 45,
                'exercise_count': 2,
                'total_sets': 7,
                'assigned_this_week': 3,
                'exercises': [
                  {'name': 'Bench press', 'sets': 4, 'reps': '8', 'rest_seconds': 90, 'target_muscle': 'chest', 'notes': null},
                  {'name': 'Dips', 'sets': 3, 'reps': '12', 'rest_seconds': 60, 'target_muscle': 'triceps', 'notes': 'slow'},
                ],
              },
            ],
          });
        }
        if (path == '/api/v1/coach/workouts' && request.method == 'POST') {
          _sent.add(request.body);
          return ok({'workout': {'id': 'w2'}});
        }
        if (path == '/api/v1/coach/workouts/w1' && request.method == 'PATCH') {
          _sent.add(request.body);
          return ok({'workout': {'id': 'w1'}});
        }
        if (path == '/api/v1/coach/workouts/w1' && request.method == 'DELETE') {
          _sent.add('delete w1');
          return ok({'status': 'deleted'});
        }
        if (path == '/api/v1/coach/assignments' && request.method == 'GET') {
          return ok({
            'items': [
              {
                'id': 'a1',
                'client_id': 'c1',
                'client_name': 'Mahmoud Live',
                'title': 'Push day',
                'scheduled_for': _dayFromToday(1).toIso8601String(),
                'status': 'scheduled',
                'program_id': 'p1',
                'program_title': 'Lean start',
                'duration_minutes': 45,
              },
              {
                'id': 'a2',
                'client_id': 'c1',
                'client_name': 'Mahmoud Live',
                'title': 'Pull day',
                'scheduled_for': _dayFromToday(-1).toIso8601String(),
                'status': 'done',
                'program_id': null,
                'program_title': null,
              },
            ],
          });
        }
        if (path == '/api/v1/coach/assignments' && request.method == 'POST') {
          _sent.add(request.body);
          return ok({'assignment': {'id': 'a3'}});
        }
        return http.Response('{}', 404);
      }),
    );

void main() {
  setUp(_sent.clear);

  test('a session arrives with its exercises and how often it is scheduled this week', () async {
    final sessions = await ApiSessionsRepository(_client()).loadSessions();
    final s = sessions.single;
    expect(s.title, 'Push day');
    expect(s.exerciseCount, 2);
    expect(s.totalSets, 7);
    expect(s.assignedThisWeek, 3);
    expect(s.exercises.first.restSeconds, 90);
    expect(s.exercises.last.notes, 'slow');
  });

  test('saving a new session posts its exercises in order', () async {
    final id = await ApiSessionsRepository(_client()).saveSession(
      title: 'Push day',
      level: 'beginner',
      durationMinutes: 45,
      exercises: const [SessionExercise(name: 'Bench press', sets: 4, reps: '8')],
    );
    expect(id, 'w2');
    final body = jsonDecode(_sent.single) as Map<String, dynamic>;
    expect((body['exercises'] as List<dynamic>).length, 1);
    expect((body['exercises'] as List<dynamic>).first['sets'], 4);
  });

  test('editing a session sends the whole list, so a removed exercise cannot survive', () async {
    await ApiSessionsRepository(_client()).saveSession(
      id: 'w1',
      title: 'Push day',
      level: 'beginner',
      exercises: const [SessionExercise(name: 'Dips')],
    );
    final body = jsonDecode(_sent.single) as Map<String, dynamic>;
    expect((body['exercises'] as List<dynamic>).length, 1);
    expect((body['exercises'] as List<dynamic>).first['name'], 'Dips');
  });

  test('a session with no description and no length sends neither field', () async {
    await ApiSessionsRepository(_client()).saveSession(
      title: 'Push day',
      level: 'beginner',
      exercises: const [SessionExercise(name: 'Dips')],
    );
    final body = jsonDecode(_sent.single) as Map<String, dynamic>;
    // The API reads a missing field as "not given" and refuses a null where it
    // expects a string or a number. Sending the null made a new session
    // impossible to save unless both were filled in.
    expect(body.containsKey('description'), isFalse);
    expect(body.containsKey('duration_minutes'), isFalse);
  });

  test('upcoming assignments carry the client, the session and the programme', () async {
    final list = await ApiAssignmentsRepository(_client()).loadUpcoming();
    expect(list.first.clientName, 'Mahmoud Live');
    expect(list.first.title, 'Push day');
    expect(list.first.programTitle, 'Lean start');
    expect(list.first.scheduledFor, _dayFromToday(1));
    expect(list.first.sent, isFalse);
    expect(list.last.sent, isTrue);
  });

  test('assigning posts the client, the session and the day', () async {
    await ApiAssignmentsRepository(_client()).assign(
      clientId: 'c1',
      workoutId: 'w1',
      date: DateTime(2026, 12, 16),
    );
    final body = jsonDecode(_sent.single) as Map<String, dynamic>;
    expect(body['client_id'], 'c1');
    expect(body['workout_id'], 'w1');
    expect(body['scheduled_for'], '2026-12-16');
  });
}
