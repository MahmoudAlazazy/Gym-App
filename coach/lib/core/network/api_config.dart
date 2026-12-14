/// Where the app finds the FIT CLUB API.
///
/// One value, one place. It arrives at build time like the other environment
/// values do:
///
///   flutter run --dart-define-from-file=env.json
///   flutter run --dart-define=API_BASE_URL=https://fitclub-api-9nnt.onrender.com
///
/// With nothing set the app stays in demo mode, exactly like it does today when
/// Supabase is not configured: no API client, no repositories, fixtures on
/// screen with the DEMO badge.
abstract final class ApiConfig {
  static const String baseUrl =
      String.fromEnvironment('API_BASE_URL', defaultValue: '');

  static bool get isConfigured => baseUrl.trim().isNotEmpty;

  /// No trailing slash, so paths can be concatenated safely.
  static String get normalizedBaseUrl {
    final value = baseUrl.trim();
    return value.endsWith('/') ? value.substring(0, value.length - 1) : value;
  }
}
