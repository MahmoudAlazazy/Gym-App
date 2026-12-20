/// Where the app finds its backend.
///
/// The console and the coach app talk to the FIT CLUB API and nothing else; the
/// address lives in `ApiConfig`, and a build with no address runs the demo
/// wiring, which reads nothing and saves nothing.
abstract final class AppConfig {
  /// Kept for the builds that still pass the old flags: a build that only sets
  /// the Supabase pair has no API address, so it runs in demo mode.
  static const String supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const String supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  static bool get isConfigured =>
      supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;
}
