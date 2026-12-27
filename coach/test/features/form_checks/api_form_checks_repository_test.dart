import 'dart:convert';

import 'package:fit_club_coach/core/network/api_client.dart';
import 'package:fit_club_coach/core/network/token_store.dart';
import 'package:fit_club_coach/features/form_checks/data/api_form_checks_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

final List<String> _calls = <String>[];

ApiFormChecksRepository _repo() => ApiFormChecksRepository(ApiClient(
      tokenStore: InMemoryTokenStore(),
      baseUrl: 'https://api.example.test',
      httpClient: MockClient((request) async {
        http.Response ok(Object data) => http.Response(jsonEncode({'data': data}), 200,
            headers: {'content-type': 'application/json'});
        final path = request.url.path;
        if (path == '/api/v1/coach/form-checks' && request.method == 'GET') {
          return ok({
            'items': [
              {
                'id': 'old-answered',
                'client_id': 'c1',
                'client_name': 'Seif El Din',
                'exercise': 'Squat',
                'video_url': 'https://cdn.test/a.mp4',
                'note': null,
                'status': 'reviewed',
                'reply': 'Knees out',
                'replied_at': '2026-12-14T18:00:00Z',
                'created_at': '2026-12-14T10:00:00Z',
                'duration_seconds': 42,
                'watched_at': '2026-12-14T17:00:00Z',
              },
              {
                'id': 'new-pending',
                'client_id': 'c2',
                'client_name': 'Noha Mostafa',
                'exercise': 'Bench press',
                'video_url': 'https://cdn.test/b.mp4',
                'note': 'Is my elbow flaring?',
                'status': 'pending',
                'reply': null,
                'replied_at': null,
                'created_at': '2026-12-15T09:00:00Z',
                'duration_seconds': 95,
                'watched_at': null,
              },
            ],
          });
        }
        if (path.startsWith('/api/v1/coach/form-checks/') && request.method == 'PATCH') {
          _calls.add('PATCH $path');
          return ok({'form_check': {'id': 'new-pending'}});
        }
        if (path.startsWith('/api/v1/coach/form-checks/') && request.method == 'POST') {
          _calls.add('POST $path ${request.body}');
          return ok({'form_check': {'id': 'new-pending'}});
        }
        return http.Response('{"error":{"code":"not_found","message":"no"}}', 404);
      }),
    ));

void main() {
  test('clips arrive with the client, the note and the length', () async {
    final list = await _repo().load();
    final pending = list.firstWhere((c) => c.id == 'new-pending');
    expect(pending.clientName, 'Noha Mostafa');
    expect(pending.exercise, 'Bench press');
    expect(pending.note, 'Is my elbow flaring?');
    expect(pending.durationLabel, '1:35');
    expect(pending.isAnswered, isFalse);
    expect(pending.isWatched, isFalse);
  });

  test('what needs an answer comes before what was answered', () async {
    final list = await _repo().load();
    expect(list.first.id, 'new-pending');
    expect(list.last.id, 'old-answered');
    expect(list.last.isAnswered, isTrue);
  });

  test('marking it watched and answering go to the clip', () async {
    _calls.clear();
    final repo = _repo();
    await repo.markWatched('new-pending');
    await repo.reply(id: 'new-pending', body: '  Elbow in, slow down  ');
    expect(_calls.first, 'PATCH /api/v1/coach/form-checks/new-pending/watched');
    expect(_calls.last, 'POST /api/v1/coach/form-checks/new-pending/reply {"reply":"Elbow in, slow down"}');
  });
}
