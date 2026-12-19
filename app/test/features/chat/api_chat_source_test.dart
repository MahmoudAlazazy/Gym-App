import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/network/api_client.dart';
import 'package:gym_app/core/network/token_store.dart';
import 'package:gym_app/features/chat/data/datasources/api_chat_source.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

http.Client _server(List<String> posts) => MockClient((request) async {
      if (request.url.path == '/api/v1/auth/me') {
        return http.Response(
          jsonEncode({
            'data': {
              'user': {
                'id': 'me-1',
                'email': 'client@fitclub.app',
                'role': 'client'
              },
            },
            'meta': {'request_id': 'r1'},
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      }
      if (request.url.path == '/api/v1/client/chat' &&
          request.method == 'GET') {
        return http.Response(
          jsonEncode({
            'data': {
              'items': [
                {
                  'id': 'm1',
                  'sender_id': 'coach-9',
                  'body': 'How did the squats feel?',
                  'created_at': '2026-12-14T17:00:00Z',
                  'read_at': null,
                },
                {
                  'id': 'm2',
                  'sender_id': 'me-1',
                  'body': 'Heavy but clean.',
                  'created_at': '2026-12-14T17:02:00Z',
                  'read_at': '2026-12-14T17:03:00Z',
                },
              ],
            },
            'meta': {'request_id': 'r2'},
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      }
      if (request.url.path == '/api/v1/client/chat' &&
          request.method == 'POST') {
        posts.add(request.body);
        return http.Response(
            jsonEncode({
              'data': {
                'message': {'id': 'm3'}
              }
            }),
            200,
            headers: {'content-type': 'application/json'});
      }
      return http.Response('{}', 404);
    });

void main() {
  test('the thread comes from the API, with my own messages marked', () async {
    final posts = <String>[];
    final source = ApiChatSource(ApiClient(
      tokenStore: InMemoryTokenStore(),
      httpClient: _server(posts),
      baseUrl: 'https://api.example.test',
    ));

    final thread = (await source.conversation()).getOrElse((_) => const []);

    expect(thread, hasLength(2));
    expect(thread[0].body, 'How did the squats feel?');
    expect(thread[0].fromMe, isFalse);
    expect(thread[1].fromMe, isTrue);
    expect(thread[1].readAt, isNotNull);
  });

  test('sending posts the body to the API', () async {
    final posts = <String>[];
    final source = ApiChatSource(ApiClient(
      tokenStore: InMemoryTokenStore(),
      httpClient: _server(posts),
      baseUrl: 'https://api.example.test',
    ));

    await source.send('On my way');

    expect(posts, hasLength(1));
    expect(jsonDecode(posts.single)['body'], 'On my way');
  });

  test('a retried send carries the same token, so the API can refuse the copy',
      () async {
    final posts = <String>[];
    final source = ApiChatSource(ApiClient(
      tokenStore: InMemoryTokenStore(),
      httpClient: _server(posts),
      baseUrl: 'https://api.example.test',
    ));

    await source.send('On my way', clientToken: 'token-abc-123');
    await source.send('On my way', clientToken: 'token-abc-123');

    final sent =
        posts.map((body) => jsonDecode(body) as Map<String, dynamic>).toList();
    expect(sent, hasLength(2));
    expect(sent[0]['client_token'], 'token-abc-123');
    expect(sent[1]['client_token'], 'token-abc-123');
  });

  test('typing says it is not served rather than pretending to be', () async {
    final source = ApiChatSource(ApiClient(
      tokenStore: InMemoryTokenStore(),
      httpClient: _server(<String>[]),
      baseUrl: 'https://api.example.test',
    ));

    expect(await source.peerTyping().isEmpty, isTrue);
  });
}
