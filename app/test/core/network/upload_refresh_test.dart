// An upload is a call like any other: an access token that expired while the
// clip was being recorded must refresh and the file must go again.
//
// Before this, only the JSON path refreshed on a 401. An upload answered 401
// threw the error at the screen, and the recording the person had just made was
// lost to a token that had expired in the background.
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:gym_app/core/network/api_client.dart';
import 'package:gym_app/core/network/token_store.dart';

class _Tokens implements TokenStore {
  _Tokens(this.access, this.refresh);

  String? access;
  String? refresh;
  int saves = 0;

  @override
  Future<String?> readAccessToken() async => access;

  @override
  Future<String?> readRefreshToken() async => refresh;

  @override
  Future<void> save(
      {required String accessToken, required String refreshToken}) async {
    access = accessToken;
    refresh = refreshToken;
    saves++;
  }

  @override
  Future<void> clear() async {
    access = null;
    refresh = null;
  }
}

void main() {
  test('an upload that meets an expired token refreshes and goes again',
      () async {
    final tokens = _Tokens('expired', 'refresh-1');
    final uploads = <String>[];
    var refreshed = false;

    final client = ApiClient(
      tokenStore: tokens,
      baseUrl: 'https://api.test',
      httpClient: MockClient((request) async {
        if (request.url.path.endsWith('/auth/refresh')) {
          refreshed = true;
          return http.Response(
            jsonEncode({
              'data': {'access_token': 'fresh', 'refresh_token': 'refresh-2'}
            }),
            200,
          );
        }
        uploads.add(request.headers['Authorization'] ?? 'none');
        if (uploads.length == 1) {
          return http.Response('{"error":{"code":"unauthorized"}}', 401);
        }
        return http.Response('{"data":{"id":"file-1"}}', 200);
      }),
    );

    final result = await client.uploadFile('/api/v1/uploads',
        bytes: const [1, 2, 3], filename: 'clip.mp4');

    expect(refreshed, isTrue, reason: 'the 401 triggered one refresh');
    expect(uploads, hasLength(2), reason: 'the file was sent again');
    expect(uploads.first, 'Bearer expired');
    expect(uploads.last, 'Bearer fresh');
    expect(result, {'id': 'file-1'});
    expect(tokens.saves, 1);
  });

  test('an upload that meets a 401 twice does not loop', () async {
    final tokens = _Tokens('expired', 'refresh-1');
    var uploads = 0;

    final client = ApiClient(
      tokenStore: tokens,
      baseUrl: 'https://api.test',
      httpClient: MockClient((request) async {
        if (request.url.path.endsWith('/auth/refresh')) {
          return http.Response(
            jsonEncode({
              'data': {'access_token': 'fresh', 'refresh_token': 'refresh-2'}
            }),
            200,
          );
        }
        uploads++;
        return http.Response('{"error":{"code":"unauthorized"}}', 401);
      }),
    );

    await expectLater(
      client.uploadFile('/api/v1/uploads',
          bytes: const [1], filename: 'clip.mp4'),
      throwsA(isA<Exception>()),
    );
    expect(uploads, 2, reason: 'one attempt, one retry, then the error');
  });
}
