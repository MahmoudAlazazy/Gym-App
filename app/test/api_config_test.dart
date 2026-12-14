import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/network/api_config.dart';

/// A build-level check, not a code read: this runs the compiled constant.
///
/// A plain build with no --dart-define must reach the deployed service, because
/// that is the build he ships. If someone sets the default back to empty, this
/// fails before the app can quietly fall back to the old authority.
void main() {
  test('a plain build points at the deployed API', () {
    expect(ApiConfig.isConfigured, isTrue);
    expect(ApiConfig.baseUrl, 'https://fitclub-api-9nnt.onrender.com');
    expect(ApiConfig.normalizedBaseUrl, isNot(endsWith('/')));
  });
}
