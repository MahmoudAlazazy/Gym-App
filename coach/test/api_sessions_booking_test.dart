import 'dart:convert';

import 'package:fit_club_coach/core/network/api_client.dart';
import 'package:fit_club_coach/core/network/token_store.dart';
import 'package:fit_club_coach/features/sessions/data/api_sessions_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

/// What the booking call actually puts on the wire.
///
/// The screen can look right and still book nothing: the appointment is one
/// POST, and a field the body leaves out is a field the server never stores.
class _Recorder extends http.BaseClient {
  final List<Map<String, dynamic>> bodies = [];
  final List<String> paths = [];
  String? method;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    method = request.method;
    paths.add(request.url.path);
    if (request is http.Request && request.body.isNotEmpty) {
      bodies.add(jsonDecode(request.body) as Map<String, dynamic>);
    }
    final body = request.method == 'POST'
        ? {
            'data': {
              'session': {
                'id': 's-1',
                'client_id': 'c-1',
                'client_name': 'أحمد سيد',
                'title': 'Push Day',
                'workout_id': 'w-1',
                'status': 'scheduled',
                'starts_at': '2026-12-20T18:00:00.000Z',
                'ends_at': '2026-12-20T19:00:00.000Z',
              },
            },
          }
        : {
            'data': {'items': <Object>[]},
          };
    return http.StreamedResponse(
      Stream<List<int>>.value(utf8.encode(jsonEncode(body))),
      200,
      headers: {'content-type': 'application/json'},
    );
  }
}

void main() {
  late _Recorder server;
  late ApiSessionsRepository repository;

  setUp(() async {
    server = _Recorder();
    final tokens = InMemoryTokenStore();
    await tokens.save(accessToken: 'a', refreshToken: 'r');
    repository = ApiSessionsRepository(ApiClient(
      tokenStore: tokens,
      httpClient: server,
      baseUrl: 'https://api.test',
    ));
  });

  test('books a session with the client, the time in UTC and the workout', () async {
    final booked = await repository.scheduleSession(
      clientId: 'c-1',
      startsAt: DateTime(2026, 12, 20, 20, 0),
      endsAt: DateTime(2026, 12, 20, 21, 0),
      workoutId: 'w-1',
      location: 'في الجيم',
      notes: 'تمرين ظهر',
    );

    expect(server.method, 'POST');
    expect(server.paths.single, '/api/v1/coach/sessions');
    final body = server.bodies.single;
    expect(body['client_id'], 'c-1');
    expect(body['workout_id'], 'w-1');
    // A local time sent without a zone would be read as the server's own clock.
    expect(body['starts_at'], endsWith('Z'));
    // The same instant, not a fixed offset: the runner's zone is UTC and the
    // phone's is Cairo, and hard-coding 18:00 here failed on every CI run.
    expect(
      DateTime.parse(body['starts_at'] as String).isAtSameMomentAs(
          DateTime(2026, 12, 20, 20, 0).toUtc()),
      isTrue,
    );
    expect(body['ends_at'], endsWith('Z'));
    expect(body['location'], 'في الجيم');
    expect(body['notes'], 'تمرين ظهر');
    expect(booked.id, 's-1');
    expect(booked.workoutId, 'w-1');
    expect(booked.clientName, 'أحمد سيد');
  });

  test('leaves out the fields the coach did not fill', () async {
    await repository.scheduleSession(
      clientId: 'c-1',
      startsAt: DateTime(2026, 12, 20, 20, 0),
      endsAt: DateTime(2026, 12, 20, 21, 0),
      notes: '',
    );

    final body = server.bodies.single;
    expect(body.containsKey('workout_id'), isFalse);
    expect(body.containsKey('location'), isFalse);
    // An empty notes field is not a note the coach wrote.
    expect(body.containsKey('notes'), isFalse);
  });
}
