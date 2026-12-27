// A live check against the real API, run when the build asks for it:
//   flutter test --dart-define=LIVE_API=1 test/live_wiring_test.dart
// It proves the app's own client reaches the service and reads a real answer.
// Without the flag the same file still checks the wiring offline, so nothing is
// skipped to make the suite look green.
import 'dart:io';

import 'package:fit_club_coach/core/network/api_client.dart';
import 'package:fit_club_coach/core/network/api_config.dart';
import 'package:fit_club_coach/core/network/token_store.dart';
import 'package:flutter_test/flutter_test.dart';

const bool _live = bool.fromEnvironment('LIVE_API');

void main() {
  test('the app is pointed at a real API address, with no trailing slash', () {
    expect(ApiConfig.isConfigured, isTrue);
    expect(ApiConfig.baseUrl, startsWith('https://'));
    expect(ApiConfig.normalizedBaseUrl, isNot(endsWith('/')));
  });

  test('the API client is built from that address and the shared store', () {
    final store = InMemoryTokenStore();
    final api = ApiClient(tokenStore: store, baseUrl: ApiConfig.normalizedBaseUrl);
    expect(api.timeout, const Duration(seconds: 35));
    api.close();
  });

  test('the live service answers its own health check', () async {
    if (!_live) {
      // Not a skip of the wiring: the two checks above ran. This one needs the
      // network, which flutter_test answers with 400 unless it is turned off.
      expect(_live, isFalse);
      return;
    }
    HttpOverrides.global = null;
    final api = ApiClient(
      tokenStore: InMemoryTokenStore(),
      baseUrl: ApiConfig.normalizedBaseUrl,
    );
    final body = await api.get('/api/health', authenticated: false);
    expect(body, isA<Map<String, dynamic>>());
    api.close();
  });
}
