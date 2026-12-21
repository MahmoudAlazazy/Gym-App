import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/network/api_client.dart';
import 'package:gym_app/core/network/token_store.dart';
import 'package:gym_app/core/session/session_holder.dart';
import 'package:gym_app/features/form_check/data/datasources/api_form_check_gateway.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

final List<String> _sent = <String>[];

ApiFormCheckGateway _gateway() => ApiFormCheckGateway(ApiClient(
      tokenStore: InMemoryTokenStore(),
      baseUrl: 'https://api.example.test',
      httpClient: MockClient((request) async {
        http.Response ok(Object data) =>
            http.Response(jsonEncode({'data': data}), 200,
                headers: {'content-type': 'application/json'});
        final path = request.url.path;
        if (path == '/api/v1/uploads') {
          return ok({'url': 'https://api.example.test/api/uploads/clip1'});
        }
        if (path == '/api/v1/client/coach') {
          return ok({
            'coach': {'id': 'coach-1'}
          });
        }
        if (path == '/api/v1/client/form-checks' && request.method == 'POST') {
          _sent.add(request.body);
          return ok({
            'form_check': {'id': 'fc1'}
          });
        }
        if (path == '/api/v1/client/form-checks' && request.method == 'GET') {
          return ok({
            'items': [
              {
                'id': 'fc1',
                'client_id': 'u1',
                'exercise': 'Squat',
                'video_url': 'https://api.example.test/api/uploads/clip1',
                'note': 'Knees caving',
                'duration_seconds': 12,
                'watched_at': null,
                'created_at': '2026-12-14T18:00:00Z',
              },
              {
                'id': 'fc2',
                'client_id': 'someone-else',
                'exercise': 'Bench',
                'video_url': 'https://x',
                'created_at': '2026-12-14T17:00:00Z',
              },
            ],
          });
        }
        if (path == '/api/v1/coach/form-checks/fc1/watched') {
          _sent.add('watched fc1');
          return ok({
            'form_check': {'id': 'fc1'}
          });
        }
        return http.Response('{}', 404);
      }),
    ));

void main() {
  setUp(() {
    _sent.clear();
    SessionHolder.instance.signedIn('u1');
  });

  test('the signed-in id comes from the one session holder', () {
    expect(_gateway().currentUserId, 'u1');
    SessionHolder.instance.signedOut();
    expect(_gateway().currentUserId, isNull);
  });

  test('a clip is uploaded first, then the row points at the uploaded URL',
      () async {
    final gateway = _gateway();
    await gateway.uploadBytes(
        path: 'u1/1.mp4', bytes: Uint8List.fromList([1, 2]), extension: 'mp4');
    final id = await gateway.insertClip(
      clientId: 'u1',
      coachId: 'coach-1',
      storagePath: 'u1/1.mp4',
      exerciseName: 'Squat',
      durationSeconds: 12,
      note: 'Knees caving',
    );
    expect(id, 'fc1');
    final body = jsonDecode(_sent.single) as Map<String, dynamic>;
    expect(body['video_url'], 'https://api.example.test/api/uploads/clip1');
    expect(body['duration_seconds'], 12);
    expect(body['exercise'], 'Squat');
  });

  test(
      'the coach list keeps only this client\'s clips and reads their length and look',
      () async {
    final clips = await _gateway().clipsForClient('u1');
    expect(clips.length, 1);
    expect(clips.single.exerciseName, 'Squat');
    expect(clips.single.durationSeconds, 12);
    expect(clips.single.watched, isFalse);
  });

  test(
      'the clip URL needs no signing, and marking it watched calls the coach route',
      () async {
    final gateway = _gateway();
    expect(
        await gateway
            .createSignedUrl('https://api.example.test/api/uploads/clip1'),
        'https://api.example.test/api/uploads/clip1');
    await gateway.markWatched('fc1');
    expect(_sent.single, 'watched fc1');
  });
}
