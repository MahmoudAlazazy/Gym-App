import 'package:supabase_flutter/supabase_flutter.dart';

/// The confirmation link, arriving from the email.
///
/// Android hands the app the URL it was opened with. When it is our own scheme,
/// the token in it is exchanged for a session here, before the first frame, so
/// the person lands signed in instead of being asked to log in again.
abstract final class DeepLink {
  static const String scheme = 'fitclub';

  /// True when [url] is ours. Kept separate so the check is testable without a
  /// client.
  static bool isOurs(String? url) =>
      url != null && url.startsWith('$scheme://confirm');

  /// Returns true when a session was established from the link.
  static Future<bool> complete(String? url) async {
    if (!isOurs(url)) return false;
    final client = Supabase.instance.client;
    if (client.auth.currentSession != null) return true;
    try {
      await client.auth.getSessionFromUrl(Uri.parse(url!));
      return client.auth.currentSession != null;
    } catch (_) {
      // An expired or already-used link: the sign-in screen is the right place
      // to land, not an error dialog over a dead token.
      return false;
    }
  }
}
