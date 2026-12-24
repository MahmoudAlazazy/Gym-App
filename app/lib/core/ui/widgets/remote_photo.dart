import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

/// A picture from the network, kept on the phone after the first look.
///
/// Every screen drew its pictures with `Image.network`, which decodes into
/// memory and forgets them: the catalogue, the coach list and the plan all
/// downloaded the same stills again on the next launch, and on a slow
/// connection they were blank until they arrived. This draws the same picture
/// with the disk cache behind it, and keeps the callers' own fallbacks: a
/// picture that fails still shows what that screen decided to show, and a
/// picture that is still arriving shows [loadingWidget] (nothing, by default,
/// which is what `Image.network` drew).
class RemotePhoto extends StatelessWidget {
  const RemotePhoto(
    this.url, {
    super.key,
    this.fit = BoxFit.cover,
    this.width,
    this.height,
    this.filterQuality,
    this.errorWidget,
    this.loadingWidget,
  });

  final String url;
  final BoxFit fit;
  final double? width;
  final double? height;
  final FilterQuality? filterQuality;

  /// What the screen draws when the picture cannot be loaded. Null draws
  /// nothing, which is what a bare `Image.network` left behind.
  final Widget? errorWidget;

  /// What the screen draws while the picture is on its way. Null draws nothing.
  final Widget? loadingWidget;

  @override
  Widget build(BuildContext context) {
    return CachedNetworkImage(
      imageUrl: url,
      fit: fit,
      width: width,
      height: height,
      filterQuality: filterQuality ?? FilterQuality.medium,
      placeholder: (_, __) => loadingWidget ?? const SizedBox.shrink(),
      errorWidget: (_, __, ___) => errorWidget ?? const SizedBox.shrink(),
    );
  }
}
