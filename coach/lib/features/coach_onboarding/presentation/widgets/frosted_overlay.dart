import 'dart:ui';

import 'package:flutter/material.dart';


/// The blur strength used by every frosted surface in the coach flow.
const double kFrostSigma = 16;

/// A real backdrop blur over whatever is painted behind the route, with a
/// light tint on top of it.
///
/// This is a [BackdropFilter], not a tinted overlay: the pixels behind it are
/// blurred by the engine. The tint only exists so white copy keeps its contrast
/// where the artwork is bright; it is deliberately light (18%) so the screen
/// still reads as blurred artwork rather than a dimmed black sheet.
class FrostedBackdrop extends StatelessWidget {
  const FrostedBackdrop({
    super.key,
    this.sigma = kFrostSigma,
    this.tint = const Color(0x1F000000),
  });

  final double sigma;
  final Color tint;

  @override
  Widget build(BuildContext context) {
    return BackdropFilter(
      filter: ImageFilter.blur(sigmaX: sigma, sigmaY: sigma, tileMode: TileMode.clamp),
      child: ColoredBox(color: tint),
    );
  }
}

/// The panel that sits on the blur: same surface, border and radius as the
/// inline fields, so a picker reads as the same system as the form.
class FrostedPanel extends StatelessWidget {
  const FrostedPanel({
    super.key,
    required this.child,
    this.radius = 22,
    this.width,
    this.maxHeight,
  });

  final Widget child;
  final double radius;
  final double? width;
  final double? maxHeight;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      constraints: maxHeight == null ? null : BoxConstraints(maxHeight: maxHeight!),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: const Color(0xFF2C2C2C)),
        boxShadow: const [
          BoxShadow(color: Color(0x66000000), blurRadius: 28, offset: Offset(0, 12)),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      // The panel is glass, not paint: a second, gentler blur inside it plus a
      // translucent dark fill, so the artwork behind shows through the panel
      // itself and not only around it.
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8, tileMode: TileMode.clamp),
          child: ColoredBox(
            color: const Color(0xB8141414),
            // A Material ancestor, transparent: text fields and ink need one
            // inside the route.
            child: Material(type: MaterialType.transparency, child: child),
          ),
        ),
      ),
    );
  }
}

/// Opens [builder] on a real blurred backdrop.
///
/// [sheet] anchors the panel to the bottom of the screen with only its top
/// corners rounded; otherwise it is centred. There is no dim barrier and no
/// Material dialog chrome: the blur is the backdrop.
Future<T?> showFrosted<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool sheet = false,
  double sigma = kFrostSigma,
}) {
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: true,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: Colors.transparent,
    transitionDuration: const Duration(milliseconds: 180),
    pageBuilder: (context, _, __) => Stack(
      children: [
        Positioned.fill(child: FrostedBackdrop(sigma: sigma)),
        SafeArea(
          child: Align(
            alignment: sheet ? Alignment.bottomCenter : Alignment.center,
            child: Padding(
              padding: EdgeInsets.fromLTRB(24, 24, 24, sheet ? 20 : 24),
              child: ConstrainedBox(
                // a sheet may not run off the screen: it takes at most 62% of it
                constraints: BoxConstraints(
                  maxHeight: sheet
                      ? MediaQuery.of(context).size.height * 0.62
                      : double.infinity,
                ),
                child: builder(context),
              ),
            ),
          ),
        ),
      ],
    ),
    transitionBuilder: (context, animation, _, child) =>
        FadeTransition(opacity: animation, child: child),
  );
}
