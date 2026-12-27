// A live round trip through the app's own network layer.
//
//   dart run tool/live_smoke.dart /tmp/coach_token2.txt
//
// Not a test and not part of the suite: it is the outside check that the
// ApiClient the coach app holds still signs, sends and unwraps against the
// deployed API, with a real token.
import 'dart:io';

import 'package:fit_club_coach/core/network/api_client.dart';
import 'package:fit_club_coach/core/network/token_store.dart';

Future<void> main(List<String> args) async {
  final path = args.isEmpty ? '/tmp/coach_token2.txt' : args.first;
  final token = File(path).readAsStringSync().trim();
  final store = InMemoryTokenStore();
  await store.save(accessToken: token, refreshToken: '');

  final api = ApiClient(
    tokenStore: store,
    baseUrl: 'https://fitclub-api-9nnt.onrender.com',
  );

  const calls = <String, String>{
    'me': '/api/v1/coach/me',
    'home': '/api/v1/coach/home',
    'clients': '/api/v1/coach/clients',
    'programs': '/api/v1/coach/programs',
    'sessions': '/api/v1/coach/sessions',
    'meals': '/api/v1/coach/meals',
    'form checks': '/api/v1/coach/form-checks',
    'conversations': '/api/v1/coach/conversations',
  };

  for (final entry in calls.entries) {
    try {
      final data = await api.get(entry.value);
      final shape = data is Map
          ? 'map(${data.length})'
          : data is List
              ? 'list(${data.length})'
              : '${data.runtimeType}';
      stdout.writeln('${entry.key.padRight(12)} ok    $shape');
    } catch (error) {
      stdout.writeln('${entry.key.padRight(12)} FAIL  $error');
    }
  }
  api.close();
}
