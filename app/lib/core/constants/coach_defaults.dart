import '../network/api_config.dart';

/// The picture a coach shows when he has not uploaded one of his own.
///
/// The artwork is the repo's `assets/images/coach_hero_clean.jpg`, uploaded once
/// to the API's own storage (the same place a coach's own photo lands), so every
/// surface loads one file from one URL instead of each screen carrying a copy.
/// A screen still falls back to the coach's initial when this image itself
/// fails to load.
abstract final class CoachDefaults {
  /// The upload the artwork lives under on the API.
  static const String uploadId = 'a51aa722-f682-42cf-a6fa-2980b91ee2cd';

  /// The hosted copy of `assets/images/coach_hero_clean.jpg`.
  static String get photoUrl =>
      '${ApiConfig.normalizedBaseUrl}/api/v1/uploads/$uploadId';

  /// True when a surface is drawing the default rather than a coach's own
  /// photo, which is what decides where a wide frame crops it.
  static bool isDefault(String? url) {
    final trimmed = url?.trim();
    return trimmed == null || trimmed.isEmpty;
  }

  /// The coach's own photo when the API carries one, the default artwork
  /// otherwise. A coach with neither a photo nor a name is not this: the
  /// screens that have no coach at all keep saying so.
  static String photoOrDefault(String? url) {
    final trimmed = url?.trim();
    return trimmed == null || trimmed.isEmpty ? photoUrl : trimmed;
  }
}
