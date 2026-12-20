import 'package:shared_preferences/shared_preferences.dart';

/// The rest length the client last chose for an exercise, kept on the device so
/// the next session starts from it instead of from the catalogue's default.
///
/// It lives in the data layer because it is storage: the screen asks for the
/// number and gives a new one, and does not know where they are kept.
class RestPreference {
  const RestPreference();

  /// Unchanged from when the screen kept this itself, so a phone that already
  /// has a saved rest length keeps it.
  static const String _prefix = 'rest_seconds:';

  Future<int?> read(String exerciseId) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt('$_prefix$exerciseId');
  }

  Future<void> write(String exerciseId, int seconds) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('$_prefix$exerciseId', seconds);
  }
}
