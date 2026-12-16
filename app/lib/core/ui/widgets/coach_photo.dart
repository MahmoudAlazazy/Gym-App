import 'package:flutter/material.dart';

import '../../constants/coach_defaults.dart';

/// A coach's picture, in the order it should never fail in: his own photo from
/// the API when the API carries one, the artwork bundled in the app when it
/// does not (or when his own photo cannot be decoded), and only then whatever
/// the surface wants to show instead.
///
/// The bundled step is a local asset, so a coach with no photo of his own is
/// drawn the same on a cold start, in airplane mode and while the API host is
/// asleep.
class CoachPhoto extends StatelessWidget {
  const CoachPhoto({
    super.key,
    this.url,
    this.fit = BoxFit.cover,
    this.alignment = Alignment.center,
    this.placeholder,
    this.fallback,
  });

  /// The coach's own photo, when the API gave one.
  final String? url;
  final BoxFit fit;
  final Alignment alignment;

  /// Drawn while a photo is still decoding. Null keeps the frame empty for that
  /// instant, which is what a list wants.
  final Widget? placeholder;

  /// The last resort, when even the bundled artwork cannot be decoded.
  final Widget? fallback;

  @override
  Widget build(BuildContext context) => _drawn(own: !CoachDefaults.isDefault(url));

  Widget _drawn({required bool own}) => Image(
        image: own ? NetworkImage(url!.trim()) : CoachDefaults.defaultPhoto,
        fit: fit,
        alignment: alignment,
        frameBuilder: placeholder == null
            ? null
            : (context, child, frame, wasSync) =>
                wasSync || frame != null ? child : placeholder!,
        // His own photo failing is the same case as having none: the bundled
        // artwork takes over, and only a broken asset reaches the fallback.
        errorBuilder: (_, __, ___) =>
            own ? _drawn(own: false) : (fallback ?? const SizedBox.shrink()),
      );
}
