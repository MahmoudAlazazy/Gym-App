/// Where the app reads its environment from.
///
/// Nothing here is hard coded: the values arrive at build time, either as
/// dart-defines or from a json file.
///
///   flutter run --dart-define-from-file=env.json
///   flutter run --dart-define=SUPABASE_URL=https://xyz.supabase.co \
///               --dart-define=SUPABASE_ANON_KEY=eyJ...
///
/// `env.example.json` in the app root is the committed template. Copy it to
/// `env.json`, fill the two values in, and keep `env.json` out of git.
///
/// With neither value set the app runs in demo mode: no client, no
/// repositories, and every screen serves its local fixtures with a DEMO badge.
/// With only one of them set that is a mistake, not a mode: [configError] says
/// which one is missing and `main()` shows it on screen instead of starting.
abstract final class AppConfig {
  static const String supabaseUrl =
      String.fromEnvironment('SUPABASE_URL', defaultValue: '');

  static const String supabaseAnonKey =
      String.fromEnvironment('SUPABASE_ANON_KEY', defaultValue: '');

  static const String brandLineOne = 'FIT';
  static const String brandLineTwo = 'CLUB';

  /// The line under the wordmark. Arabic in the Arabic build; the wordmark
  /// itself stays Latin.
  static const String brandTagline = 'اتمرن مع مدرب حقيقي';

  static bool get hasUrl => supabaseUrl.trim().isNotEmpty;
  static bool get hasAnonKey => supabaseAnonKey.trim().isNotEmpty;

  /// Both values present: the app talks to the real project.
  static bool get isBackendConfigured => hasUrl && hasAnonKey;

  /// Neither value present: the app runs on its local fixtures.
  static bool get useDemoData => !hasUrl && !hasAnonKey;

  /// A half-filled environment. Null when the configuration is usable (either
  /// complete or empty).
  static String? get configError {
    if (hasUrl == hasAnonKey) {
      if (!hasUrl) return null;
      final urlProblem = _urlProblem(supabaseUrl.trim());
      return urlProblem;
    }
    if (!hasUrl) {
      return 'SUPABASE_ANON_KEY is set but SUPABASE_URL is empty.\n\n'
          'Set both, or neither. With neither the app starts in demo mode.';
    }
    return 'SUPABASE_URL is set but SUPABASE_ANON_KEY is empty.\n\n'
        'Set both, or neither. With neither the app starts in demo mode.';
  }

  static String? _urlProblem(String url) {
    final uri = Uri.tryParse(url);
    if (uri == null || !uri.hasScheme || uri.host.isEmpty) {
      return 'SUPABASE_URL is not a URL: "$url"\n\n'
          'It looks like https://<project-ref>.supabase.co';
    }
    if (uri.scheme != 'https' && uri.scheme != 'http') {
      return 'SUPABASE_URL must start with https:// (got "${uri.scheme}://").';
    }
    return null;
  }
}
