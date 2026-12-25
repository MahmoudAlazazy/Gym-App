/// Where the app finds the FIT CLUB API.
///
/// One value, one place. It arrives at build time like the other environment
/// values do:
///
///   flutter run --dart-define-from-file=env.json
///   flutter run --dart-define=API_BASE_URL=https://fitclub-api-9nnt.onrender.com
///
/// The deployed service is the default, because the coach's account is served by
/// the API now and an app that shipped without a base URL would fall back to the
/// old authority. A define still wins, so a local or staging API is one flag
/// away.
abstract final class ApiConfig {
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://fitclub-api-9nnt.onrender.com',
  );

  static bool get isConfigured => baseUrl.trim().isNotEmpty;

  /// A build that was told to run on the sample rows instead of a server:
  ///
  ///   flutter run --dart-define=DEMO_BACKEND=true
  ///
  /// It is a decision made at build time, not a side effect of a missing
  /// address, so a release build never lands on the demo backend by accident
  /// and the demo wiring is still one flag away for a design review.
  static const bool useDemoBackend =
      bool.fromEnvironment('DEMO_BACKEND', defaultValue: false);

  /// No trailing slash, so paths can be concatenated safely.
  static String get normalizedBaseUrl {
    final value = baseUrl.trim();
    return value.endsWith('/') ? value.substring(0, value.length - 1) : value;
  }
}
