import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';

/// The cache every network picture in the app goes through.
///
/// The app leaves it unset, so the pictures use the plugin's own cache on the
/// phone's disk. A test wraps its tree in an [ImageCacheScope] and the pictures
/// inside it answer from wherever the test says, which is the only way a widget
/// test can load one at all: the plugin reaches for `path_provider`, and a test
/// binding has none.
class ImageCacheScope extends InheritedWidget {
  const ImageCacheScope({
    super.key,
    required this.cacheManager,
    required super.child,
  });

  final BaseCacheManager cacheManager;

  static BaseCacheManager? of(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<ImageCacheScope>()
      ?.cacheManager;

  @override
  bool updateShouldNotify(ImageCacheScope oldWidget) =>
      oldWidget.cacheManager != cacheManager;
}

/// A picture that came from the network, decoded at the size it is drawn and
/// kept on the phone.
///
/// It is one widget for every network picture in the app, so the cache has one
/// seam: the nearest [ImageCacheScope] above it, or the plugin's own cache when
/// there is none.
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
      cacheManager: ImageCacheScope.of(context),
      width: width,
      height: height,
      fit: fit,
      memCacheWidth: decodeWidth,
      placeholder: (context, url) => quiet,
      errorWidget: (context, url, error) => broken,
    );
  }
}
