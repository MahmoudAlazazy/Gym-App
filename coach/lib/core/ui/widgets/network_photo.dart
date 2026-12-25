import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';

/// A picture that came from the network, decoded at the size it is drawn and
/// kept on the phone.
///
/// It is one widget for every network picture in the app so the cache has one
/// seam: [cacheManager] is null in the app (the plugin's own cache, on disk) and
/// a test hands in a manager that answers from memory. Without that seam the
/// widget tests could not run at all: the plugin reaches for `path_provider`,
/// which a test binding does not have, and the load failed before the fallback
/// could be drawn.
class NetworkPhoto extends StatelessWidget {
  const NetworkPhoto({
    super.key,
    required this.url,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.decodeWidth,
    this.placeholder,
    this.fallback,
  });

  /// The cache the pictures go through. Null means the plugin's own.
  @visibleForTesting
  static BaseCacheManager? cacheManager;

  final String url;
  final double? width;
  final double? height;
  final BoxFit fit;

  /// The width the picture is decoded at, in device pixels.
  final int? decodeWidth;

  /// Drawn while the picture is on its way. Nothing when not given.
  final Widget? placeholder;

  /// Drawn when the picture cannot be loaded at all: the screen's own mark,
  /// never the framework's red X.
  final Widget? fallback;

  @override
  Widget build(BuildContext context) {
    final quiet = placeholder ?? const SizedBox.shrink();
    final broken = fallback ?? const SizedBox.shrink();
    return CachedNetworkImage(
      imageUrl: url,
      cacheManager: cacheManager,
      width: width,
      height: height,
      fit: fit,
      memCacheWidth: decodeWidth,
      placeholder: (context, url) => quiet,
      errorWidget: (context, url, error) => broken,
    );
  }
}
