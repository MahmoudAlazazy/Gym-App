import 'dart:typed_data';

/// Storing his profile photo, and pointing his profile at it.
///
/// One fixed path per person, so replacing a photo replaces the file instead of
/// leaving an orphan the app has no way to delete.
abstract interface class AvatarRepository {
  /// Uploads [bytes] as the signed-in user's photo and returns the URL now on
  /// his profile. The URL carries a version, so a replaced photo is not served
  /// from an old cache.
  Future<String> upload({required Uint8List bytes, required String extension});
}
