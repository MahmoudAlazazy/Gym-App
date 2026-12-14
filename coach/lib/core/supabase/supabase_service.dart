import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/app_config.dart';

/// The one place the app reaches for the Supabase client.
///
/// Screens never touch this directly: they are given a repository, and the
/// repository is given a client. That is what lets the whole UI be rendered in
/// a test with no network and no backend.
abstract final class SupabaseService {
  static SupabaseClient? _client;

  /// Set once at start-up, and by tests that do not need a backend.
  static void setClient(SupabaseClient? client) => _client = client;

  static bool get isReady => _client != null;

  static SupabaseClient get client {
    final client = _client;
    if (client == null) {
      throw StateError(
        'No Supabase client. Call Supabase.initialize first, or run with '
        'SUPABASE_URL and SUPABASE_ANON_KEY defined.',
      );
    }
    return client;
  }

  static bool get isConfigured => AppConfig.isConfigured;
}
