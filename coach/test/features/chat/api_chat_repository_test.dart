import 'dart:convert';

import 'package:fit_club_coach/core/network/api_client.dart';
import 'package:fit_club_coach/core/network/token_store.dart';
import 'package:fit_club_coach/features/chat/data/api_chat_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

ApiChatRepository _repo(List<String> sent) => ApiChatRepository(ApiClient(
      tokenStore: InMemoryTokenStore(),
      baseUrl: 'https://api.example.test',
      httpClient: MockClient((request) async {
        http.Response ok(Object data) => http.Response(jsonEncode({'data': data}), 200,
            headers: {'content-type': 'application/json'});
        if (request.url.path == '/api/v1/coach/conversations') {
          return ok({
            'items': [
              {
                'client_id': 'c1',
                'client_name': 'Mahmoud',
                'avatar_url': null,
                'last_message': 'Hi coach',
                'last_at': '2026-12-14T18:00:00Z',
                'unread': 2,
              },
            ],
          });
        }
        if (request.url.path == '/api/v1/coach/chat/c1' && request.method == 'GET') {
          return ok({
            'items': [
              {'id': 'a', 'sender_id': 'c1', 'body': 'Hi coach', 'created_at': '2026-12-14T18:00:00Z', 'read_at': null},
              {'id': 'b', 'sender_id': 'coach-9', 'body': 'Welcome', 'created_at': '2026-12-14T18:01:00Z', 'read_at': null},
            ],
          });
        }
        if (request.url.path == '/api/v1/coach/chat/c1' && request.method == 'POST') {
          sent.add(request.body);
          return ok({'message': {'id': 'z'}});
        }
        return http.Response('{}', 404);
      }),
    ));

void main() {
  test('the inbox is the API conversations list with its unread count', () async {
    final list = (await _repo(<String>[]).loadConversations()).getOrElse((_) => const []);
    expect(list.single.name, 'Mahmoud');
    expect(list.single.unread, 2);
    expect(list.single.lastBody, 'Hi coach');
  });

  test('in a thread, what the client did not send is mine', () async {
    final thread = (await _repo(<String>[]).loadThread('c1')).getOrElse((_) => const []);
    expect(thread[0].fromMe, isFalse);
    expect(thread[1].fromMe, isTrue);
  });

  test('sending posts the body to that client', () async {
    final sent = <String>[];
    final result = await _repo(sent).send(clientId: 'c1', body: 'See you at 6');
    expect(result.isRight(), isTrue, reason: 'the send reached the API');
    expect(jsonDecode(sent.single)['body'], 'See you at 6');
  });
}
