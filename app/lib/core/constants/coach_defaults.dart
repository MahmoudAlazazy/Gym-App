import 'package:flutter/widgets.dart';

/// The picture a coach shows when he has not uploaded one of his own.
///
/// The artwork ships inside the app (`assets/images/coach_hero_clean.jpg`), so
/// the default is drawn from the bundle and never waits on the network: it is
/// there on a cold start, in airplane mode, and when the API host is asleep. A
/// coach who has his own photo still loads it from the API; a surface still
/// falls back to the coach's initial when even the bundled asset cannot be
/// decoded.
abstract final class CoachDefaults {
  /// The bundled artwork, the same file the repo has always carried.
  static const String assetPath = 'assets/images/coach_hero_clean.jpg';

  /// The bundled artwork as an image provider.
  static const AssetImage defaultPhoto = AssetImage(assetPath);

  /// True when a surface is drawing the default rather than a coach's own
  /// photo, which is what decides where a wide frame crops it.
  static bool isDefault(String? url) {
    final trimmed = url?.trim();
    return trimmed == null || trimmed.isEmpty || isPlaceholder(trimmed);
  }

  /// The demo directory was seeded with `picsum.photos` links, which answer
  /// with a random photograph: a landscape is not a coach's face. They count
  /// as no photo, so the card draws the default instead of a stranger's view.
  static bool isPlaceholder(String? url) {
    final host = Uri.tryParse(url?.trim() ?? '')?.host ?? '';
    return host == 'picsum.photos' || host.endsWith('.picsum.photos');
  }

  /// The coach's own photo when the API carries one, the bundled artwork
  /// otherwise. Nothing here reaches the network for the default.
  static ImageProvider photoOrDefault(String? url) {
    final trimmed = url?.trim();
    return trimmed == null || trimmed.isEmpty
        ? defaultPhoto
        : NetworkImage(trimmed);
  }
}
