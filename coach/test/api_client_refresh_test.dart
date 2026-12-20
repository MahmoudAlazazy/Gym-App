import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:fit_club_coach/core/network/api_client.dart';
import 'package:fit_club_coach/core/network/token_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

/// One refresh for the whole app, and one client to do it with.
///
/// `ApiClient` keeps its in-flight refresh on a field, so the promise in its
/// doc comment ("ten screens hitting an expired token cause one refresh and not
/// ten") only holds while the app builds one client. It built ten: every
/// repository in `AppScope.live` constructed its own. These two checks pin the
/// behaviour and then the wiring that makes it true.

/// Answers 401 until the token it is shown is the refreshed one, and counts the
/// refresh calls it was asked for.
class _Server extends http.BaseClient {
  /// Long enough that five requests reach the 401 before the refresh answers,
  /// which is the case the single-flight guard exists for.
  static const Duration refreshDelay = Duration(milliseconds: 20);
  int refreshes = 0;
  String? token;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    if (request.url.path == '/api/v1/auth/refresh') {
      refreshes++;
      await Future<void>.delayed(refreshDelay);
      token = 'new';
      return _json(200, {
        'data': {'access_token': 'new', 'refresh_token': 'refresh-2'},
      });
    }
    final shown = request.headers['Authorization'];
    if (shown != 'Bearer $token') {
      return _json(401, {
        'error': {'code': 'token_expired', 'message': 'expired'},
      });
    }
    return _json(200, {
      'data': {'ok': true},
    });
  }

  http.StreamedResponse _json(int status, Object body) => http.StreamedResponse(
        Stream<List<int>>.value(utf8.encode(jsonEncode(body))),
        status,
        headers: {'content-type': 'application/json'},
      );
}

void main() {
  test('five screens on an expired token cause one refresh, not five', () async {
    final server = _Server();
    final tokens = InMemoryTokenStore();
    await tokens.save(accessToken: 'old', refreshToken: 'refresh-1');
    final client = ApiClient(
      tokenStore: tokens,
      httpClient: server,
      baseUrl: 'https://api.test',
    );

    final answers = await Future.wait([
      for (var i = 0; i < 5; i++) client.get('/api/v1/clients/$i'),
    ]);

    expect(server.refreshes, 1);
    expect(answers.every((a) => a is Map && a['ok'] == true), isTrue);
    expect(await tokens.readAccessToken(), 'new');
  });

  test('a refresh that is refused ends the session instead of repeating', () async {
    final server = _Server();
    final tokens = InMemoryTokenStore();
    // No refresh token: nothing can be refreshed.
    await tokens.save(accessToken: 'old', refreshToken: '');
    var ended = 0;
    final client = ApiClient(
      tokenStore: tokens,
      httpClient: server,
      baseUrl: 'https://api.test',
      onSessionExpired: () => ended++,
    );

    await expectLater(client.get('/api/v1/clients'), throwsA(isA<Exception>()));

    expect(server.refreshes, 0, reason: 'nothing was sent without a refresh token');
    expect(ended, 1);
    expect(await tokens.readAccessToken(), isNull, reason: 'the pair is cleared');
  });

  test('the app builds one client and every repository is given it', () {
    final builders = <String>[];

    for (final entity in Directory('lib').listSync(recursive: true)) {
      if (entity is! File || !entity.path.endsWith('.dart')) continue;
      final source = entity.readAsStringSync();
      // The constructor call itself, not the type in a signature.
      // The call itself: a declaration or a type in a signature is not one.
      for (final match in RegExp(r'[=(,]\s*ApiClient\s*\(').allMatches(source)) {
        final line = source.substring(0, match.start).split('\n').length;
        builders.add('${entity.path}:$line');
      }
    }

    expect(builders, hasLength(1),
        reason: 'a second ApiClient is a second refresh: ${builders.join(', ')}');
    expect(builders.single, startsWith('lib/core/di/app_scope.dart:'));
  });
}
