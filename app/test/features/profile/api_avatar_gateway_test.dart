import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/network/api_client.dart';
import 'package:gym_app/core/network/token_store.dart';
import 'package:gym_app/features/profile/data/datasources/api_avatar_gateway.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

final List<String> _sent = <String>[];

ApiAvatarGateway _gateway() => ApiAvatarGateway(ApiClient(
      tokenStore: InMemoryTokenStore(),
      baseUrl: 'https://api.example.test',
      httpClient: MockClient((request) async {
        if (request.url.path == '/api/v1/uploads') {
          return http.Response(
            jsonEncode({
              'data': {'url': 'https://api.example.test/api/uploads/abc'}
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        if (request.url.path == '/api/v1/auth/me' &&
            request.method == 'PATCH') {
          _sent.add(request.body);
          return http.Response(
              jsonEncode({
                'data': {
                  'user': {'id': 'u1'}
                }
              }),
              200,
              headers: {'content-type': 'application/json'});
        }
        return http.Response('{}', 404);
      }),
    ));

void main() {
  setUp(_sent.clear);

  test('the photo is uploaded, then the profile is pointed at its URL',
      () async {
    final url = await _gateway()
        .upload(bytes: Uint8List.fromList([1, 2, 3]), extension: 'jpg');
    expect(url, 'https://api.example.test/api/uploads/abc');
    expect(jsonDecode(_sent.single)['avatar_url'], url);
  });
}
