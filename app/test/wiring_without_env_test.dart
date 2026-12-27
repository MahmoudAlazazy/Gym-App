import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/di/service_locator.dart';
import 'package:gym_app/core/network/api_config.dart';

/// A clone, `flutter pub get`, `flutter run`: no dart-define, no env.json.
/// These two facts are what make that flow talk to the API.
void main() {
  test('a plain build points at the deployed API', () {
    expect(ApiConfig.isConfigured, isTrue);
    expect(
        ApiConfig.normalizedBaseUrl, 'https://fitclub-api-9nnt.onrender.com');
  });

  test('the locator builds the API use cases with no environment file', () {
    ServiceLocator.init();
    expect(ServiceLocator.signIn, isNotNull, reason: 'sign-in goes to the API');
    expect(ServiceLocator.signUp, isNotNull,
        reason: 'the register form creates the account on the API');
    expect(ServiceLocator.loadGoalProfile, isNotNull,
        reason: 'the questionnaire after sign-up saves to the API');
    expect(ServiceLocator.catalogueRepository, isNotNull);
  });
}
