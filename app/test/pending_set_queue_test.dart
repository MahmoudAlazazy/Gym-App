// A set ticked in the gym reaches the server, or waits on the phone until it can.
//
// The queue is the reason a dropped connection no longer costs a logged set, and
// the API upserts on (assignment, exercise, set_number) so a retry cannot double
// the row. These tests drive the queue directly and the session source through a
// client that fails and then works.
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:gym_app/core/network/api_client.dart';
import 'package:gym_app/core/network/token_store.dart';
import 'package:gym_app/features/workouts/data/datasources/api_session_source.dart';
import 'package:gym_app/features/workouts/data/pending_set_queue.dart';

class _Tokens implements TokenStore {
  @override
  Future<String?> readAccessToken() async => 'token';

  @override
  Future<String?> readRefreshToken() async => 'refresh';

  @override
  Future<void> save(
      {required String accessToken, required String refreshToken}) async {}

  @override
  Future<void> clear() async {}
}

const _set = PendingSet(
  assignmentId: 'a-1',
  exerciseId: 'e-1',
  setNumber: 2,
  reps: 10,
  weightKg: 40,
);

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('a queued set survives a new queue object', () async {
    await PendingSetQueue().add(_set);
    final read = await PendingSetQueue().read();
    expect(read, hasLength(1));
    expect(read.single.key, 'a-1|e-1|2');
    expect(read.single.reps, 10);
    expect(read.single.weightKg, 40);
  });

  test('the same set queued twice is one row, with the newer values', () async {
    final queue = PendingSetQueue();
    await queue.add(_set);
    await queue.add(const PendingSet(
        assignmentId: 'a-1', exerciseId: 'e-1', setNumber: 2, reps: 12));
    final read = await queue.read();
    expect(read, hasLength(1));
    expect(read.single.reps, 12);
    expect(read.single.weightKg, isNull);
  });

  test('a flush that fails keeps the set and stops', () async {
    final queue = PendingSetQueue();
    await queue.add(_set);
    final sent = await queue.flush((_) async => throw StateError('offline'));
    expect(sent, 0);
    expect(await queue.read(), hasLength(1));
  });

  test('a flush that succeeds empties the queue', () async {
    final queue = PendingSetQueue();
    await queue.add(_set);
    final seen = <String>[];
    final sent = await queue.flush((set) async => seen.add(set.key));
    expect(sent, 1);
    expect(seen, ['a-1|e-1|2']);
    expect(await queue.read(), isEmpty);
  });

  test('a set that cannot be sent is queued, and the next session sends it',
      () async {
    var online = false;
    final bodies = <String>[];
    final client = ApiClient(
      tokenStore: _Tokens(),
      baseUrl: 'https://api.test',
      httpClient: MockClient((request) async {
        if (request.url.path.endsWith('/start')) {
          return http.Response('{"data":{}}', 200);
        }
        if (!online) return http.Response('{"error":{"code":"down"}}', 503);
        bodies.add(request.body);
        return http.Response('{"data":{}}', 200);
      }),
    );
    final queue = PendingSetQueue();
    final source = ApiSessionSource(client, pendingSets: queue);

    await source.logSet(
      assignmentId: 'a-1',
      exerciseId: 'e-1',
      setNumber: 2,
      reps: 10,
      weightKg: 40,
    );
    expect(await queue.read(), hasLength(1),
        reason: 'the set is kept on the device instead of being lost');

    online = true;
    await source.start('a-1');
    expect(await queue.read(), isEmpty, reason: 'opening a session retries');
    expect(bodies, hasLength(1));
    expect(jsonDecode(bodies.single)['set_number'], 2);
    expect(jsonDecode(bodies.single)['exercise_id'], 'e-1');
  });

  test('a set with no exercise id is never queued', () async {
    final client = ApiClient(
      tokenStore: _Tokens(),
      baseUrl: 'https://api.test',
      httpClient: MockClient((_) async => http.Response('{"data":{}}', 200)),
    );
    final queue = PendingSetQueue();
    final source = ApiSessionSource(client, pendingSets: queue);
    await source.logSet(assignmentId: 'a-1', exerciseId: '', setNumber: 1);
    expect(await queue.read(), isEmpty);
  });
}
