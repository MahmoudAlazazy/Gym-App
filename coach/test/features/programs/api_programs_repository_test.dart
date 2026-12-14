import 'dart:convert';

import 'package:fit_club_coach/core/network/api_client.dart';
import 'package:fit_club_coach/core/network/token_store.dart';
import 'package:fit_club_coach/features/programs/data/api_programs_repository.dart';
import 'package:fit_club_coach/features/programs/domain/training_program.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

final List<String> _sent = <String>[];

ApiProgramsRepository _repo() => ApiProgramsRepository(ApiClient(
      tokenStore: InMemoryTokenStore(),
      baseUrl: 'https://api.example.test',
      httpClient: MockClient((request) async {
        http.Response ok(Object data) => http.Response(jsonEncode({'data': data}), 200,
            headers: {'content-type': 'application/json'});
        final path = request.url.path;
        if (path == '/api/v1/coach/programs' && request.method == 'GET') {
          return ok({
            'items': [
              {
                'id': 'p1',
                'title': 'Lean start',
                'weeks': 4,
                'goal': 'build_muscle',
                'notes': null,
                'assigned_clients': 2,
                'created_at': '2026-12-07T10:00:00Z',
                'days': [
                  {'week_index': 1, 'day_of_week': 1, 'workout_id': 'w1', 'label': 'Push', 'workout_title': 'Push day'},
                  {'week_index': 1, 'day_of_week': 2, 'workout_id': null, 'label': 'Cardio', 'workout_title': null},
                ],
              },
            ],
          });
        }
        if (path == '/api/v1/coach/programs' && request.method == 'POST') {
          _sent.add(request.body);
          return ok({'program': {'id': 'p2'}});
        }
        if (path == '/api/v1/coach/programs/p1' && request.method == 'PATCH') {
          _sent.add(request.body);
          return ok({'program': {'id': 'p1'}});
        }
        if (path == '/api/v1/coach/programs/p1/days' && request.method == 'PUT') {
          _sent.add(request.body);
          return ok({'days': [], 'message': 'Grid saved.'});
        }
        if (path == '/api/v1/coach/programs/p1' && request.method == 'DELETE') {
          _sent.add('delete p1');
          return ok({'status': 'deleted'});
        }
        return http.Response('{}', 404);
      }),
    ));

void main() {
  setUp(_sent.clear);

  test('a programme arrives with its day grid and how many clients hold it', () async {
    final programs = await _repo().loadPrograms();
    final p = programs.single;
    expect(p.title, 'Lean start');
    expect(p.weeks, 4);
    expect(p.assignedClients, 2);
    expect(p.days.length, 2);
    expect(p.dayAt(1, 1).workoutTitle, 'Push day');
    expect(p.dayAt(1, 2).label, 'Cardio');
    expect(p.dayAt(1, 2).isRest, isFalse);
    expect(p.dayAt(3, 5).isRest, isTrue);
  });

  test('creating a programme returns the id the server made', () async {
    expect(await _repo().createProgram(title: 'Lean start', weeks: 4, goal: 'build_muscle'), 'p2');
    final body = jsonDecode(_sent.single) as Map<String, dynamic>;
    expect(body['title'], 'Lean start');
    expect(body['weeks'], 4);
  });

  test('editing clears a field that was emptied', () async {
    await _repo().updateProgram(id: 'p1', title: 'Lean start', weeks: 6, goal: '', notes: '');
    final body = jsonDecode(_sent.single) as Map<String, dynamic>;
    expect(body['weeks'], 6);
    expect(body['goal'], isNull);
    expect(body['notes'], isNull);
  });

  test('saving the grid leaves rest days out, so a rest day is the absence of a row', () async {
    await _repo().saveDays('p1', const [
      ProgramDay(weekIndex: 1, dayOfWeek: 1, workoutId: 'w1', label: 'Push'),
      ProgramDay(weekIndex: 1, dayOfWeek: 2),
      ProgramDay(weekIndex: 1, dayOfWeek: 3, label: 'Cardio'),
    ]);
    final body = jsonDecode(_sent.single) as Map<String, dynamic>;
    final days = (body['days'] as List<dynamic>).cast<Map<String, dynamic>>();
    expect(days.length, 2);
    expect(days.first['workout_id'], 'w1');
    expect(days.last['label'], 'Cardio');
    expect(days.last['workout_id'], isNull);
  });

  test('deleting removes the programme by id', () async {
    await _repo().deleteProgram('p1');
    expect(_sent.single, 'delete p1');
  });
}
