import 'dart:async';
import 'dart:convert';

import 'package:fit_club_coach/core/network/api_client.dart';
import 'package:fit_club_coach/core/network/token_store.dart';
import 'package:fit_club_coach/features/chat/data/api_chat_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// A thread that grows when the stream says a message arrived.
///
/// The point of the test is the clock: with the stream working, the new message
/// arrives on the event, not on the four-second poll.
void main() {
  test('a message on the stream reaches the thread without waiting for a poll', () async {
    final events = StreamController<List<int>>();
    var messages = [
      {'id': 'a', 'sender_id': 'c1', 'body': 'Hi coach', 'created_at': '2026-12-14T18:00:00Z'},
    ];

    final client = MockClient.streaming((request, bodyStream) async {
      if (request.url.path.endsWith('/stream')) {
        return http.StreamedResponse(events.stream, 200,
            headers: {'content-type': 'text/event-stream'});
      }
      return http.StreamedResponse(
        Stream.value(utf8.encode(jsonEncode({
          'data': {'items': messages},
        }))),
        200,
        headers: {'content-type': 'application/json'},
      );
    });

    final repo = ApiChatRepository(ApiClient(
      tokenStore: InMemoryTokenStore(),
      baseUrl: 'https://api.example.test',
      httpClient: client,
      // A long poll interval, so anything that arrives sooner than this came
      // from the stream and not from asking again.
      timeout: const Duration(seconds: 5),
    ), pollInterval: const Duration(seconds: 30));

    final seen = <List<String>>[];
    final arrived = Completer<void>();
    final sub = repo.watchThread('c1').listen((thread) {
      seen.add([for (final m in thread) m.id]);
      if (seen.length == 2 && !arrived.isCompleted) arrived.complete();
    });

    // The first read is the thread as it stands.
    await Future<void>.delayed(const Duration(milliseconds: 200));
    expect(seen.first, ['a']);

    // The coach's client sends: the API writes it and announces it.
    messages = [
      ...messages,
      {'id': 'b', 'sender_id': 'c1', 'body': 'Sent my check-in', 'created_at': '2026-12-14T18:02:00Z'},
    ];
    events.add(utf8.encode('event: message\ndata: {"id":"b"}\n\n'));

    await arrived.future.timeout(const Duration(seconds: 3));
    expect(seen.last, ['a', 'b']);

    await sub.cancel();
    await events.close();
  });
}
