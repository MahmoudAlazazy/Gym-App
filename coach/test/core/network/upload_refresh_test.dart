import 'dart:convert';

import 'package:fit_club_coach/core/error/app_exception.dart';
import 'package:fit_club_coach/core/network/api_client.dart';
import 'package:fit_club_coach/core/network/token_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// An upload with an expired token.
///
/// A clip or a photo can be picked, encoded and sent minutes after the app was
/// last used, so the access token is often stale by the time it arrives. The
/// server refuses it before it stores anything, which is what makes one retry
/// safe: the file was never saved, so sending it again with the fresh token
/// uploads it once, not twice.

const String _upload = '/api/v1/coach/me/avatar';
const String _refresh = '/api/v1/auth/refresh';

void main() {
  test('an upload refused for an expired token is sent again with the new one', () async {
    final store = InMemoryTokenStore();
    await store.save(accessToken: 'stale', refreshToken: 'refresh-1');
    final calls = <String>[];

    final client = MockClient((request) async {
      calls.add('${request.method} ${request.url.path}');
      if (request.url.path == _refresh) {
        return http.Response(
            jsonEncode({
              'data': {'access_token': 'fresh', 'refresh_token': 'refresh-2'}
            }),
            200,
            headers: {'content-type': 'application/json'});
      }
      final bearer = request.headers['authorization'];
      if (bearer == 'Bearer fresh') {
        return http.Response(jsonEncode({'data': {'url': 'https://cdn.test/a.jpg'}}), 200,
            headers: {'content-type': 'application/json'});
      }
      return http.Response(
          jsonEncode({
            'error': {'code': 'unauthorized', 'message': 'Token expired.'}
          }),
          401,
          headers: {'content-type': 'application/json'});
    });

    final api = ApiClient(
      tokenStore: store,
      httpClient: client,
      baseUrl: 'https://api.example.test',
    );

    final result = await api.uploadFile(_upload,
        bytes: [1, 2, 3], filename: 'a.jpg', contentType: 'image/jpeg');

    expect(result, {'url': 'https://cdn.test/a.jpg'});
    expect(calls.where((c) => c.contains(_refresh)).length, 1, reason: 'one refresh, not one per try');
    expect(calls.where((c) => c.contains(_upload)).length, 2, reason: 'the file went up once it had a token');
    expect(await store.readAccessToken(), 'fresh');
  });

  test('a second refusal is the answer, and the session ends', () async {
    var sessionExpired = 0;
    final store = InMemoryTokenStore();
    await store.save(accessToken: 'stale', refreshToken: 'refresh-1');

    final client = MockClient((request) async {
      if (request.url.path == _refresh) {
        return http.Response('{"error":{"code":"unauthorized"}}', 401,
            headers: {'content-type': 'application/json'});
      }
      return http.Response('{"error":{"code":"unauthorized","message":"no"}}', 401,
          headers: {'content-type': 'application/json'});
    });

    final api = ApiClient(
      tokenStore: store,
      httpClient: client,
      baseUrl: 'https://api.example.test',
      onSessionExpired: () => sessionExpired++,
    );

    await expectLater(
      api.uploadFile(_upload, bytes: [1], filename: 'a.jpg'),
      throwsA(isA<AppException>().having((e) => e.code, 'code', 'session_expired')),
    );
    expect(sessionExpired, 1);
    expect(await store.readAccessToken(), isNull, reason: 'a dead session leaves nothing stored');
  });
}
