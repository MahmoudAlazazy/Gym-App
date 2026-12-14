import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fit_club_coach/core/di/app_scope.dart';
import 'package:fit_club_coach/features/auth/data/api_coach_repository.dart';
import 'package:fit_club_coach/core/network/api_config.dart';

/// A clone, `flutter pub get`, `flutter run`: no dart-define, no env.json.
/// These are the facts that make that flow talk to the API instead of the demo
/// backend.
void main() {
  test('a plain build points at the deployed API', () {
    expect(ApiConfig.isConfigured, isTrue);
    expect(ApiConfig.normalizedBaseUrl, 'https://fitclub-api-9nnt.onrender.com');
  });

  test('a plain build wires the API repositories, not the demo ones', () {
    final scope = AppScope.forThisBuild(child: const SizedBox()) as AppScope;
    expect(scope.demo, isFalse, reason: 'the demo backend is for a build with no API');
    expect(scope.coach, isA<ApiCoachRepository>(),
        reason: 'sign-in and registration go to the API');
    expect(scope.home, isNotNull, reason: 'the dashboard reads /api/v1/coach/home');
    expect(scope.clients, isNotNull);
    expect(scope.programs, isNotNull);
  });
}
