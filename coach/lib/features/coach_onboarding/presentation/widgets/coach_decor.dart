import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/ui/theme/app_colors.dart';

/// The angular red slashes his coach screens sit on. Painted, not an image, so
/// the same backdrop works at any size and carries no third-party artwork.
class CoachBackdrop extends StatelessWidget {
  const CoachBackdrop({super.key, this.wedge = false});

  /// The bright corner wedge appears on the success screen only.
  final bool wedge;

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: CustomPaint(painter: _BackdropPainter(wedge: wedge)),
    );
  }
}

class _BackdropPainter extends CustomPainter {
  const _BackdropPainter({required this.wedge});

  final bool wedge;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final rect = Rect.fromLTWH(0, 0, w, h);
    canvas.drawRect(rect, Paint()..color = AppColors.background);

    // Broad band, top right down to the lower left.
    final band = Path()
      ..moveTo(w * 1.04, -h * 0.02)
      ..lineTo(w * 0.46, -h * 0.02)
      ..lineTo(-w * 0.04, h * 0.70)
      ..lineTo(w * 0.34, h * 0.70)
      ..close();
    canvas.drawPath(
      band,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [Color(0xFF4A0C12), Color(0xFF16070A), Color(0x00000000)],
          stops: [0, 0.45, 1],
        ).createShader(rect),
    );

    // A thin lit edge on the band, the way his reference catches the light.
    final edge = Path()
      ..moveTo(w * 1.04, h * 0.06)
      ..lineTo(w * 0.60, -h * 0.02)
      ..lineTo(w * 0.20, h * 0.66)
      ..lineTo(w * 0.26, h * 0.66)
      ..close();
    canvas.drawPath(edge, Paint()..color = const Color(0x1FE6171F));

    // Lower band, shallower, under the photo.
    final low = Path()
      ..moveTo(w * 1.04, h * 0.80)
      ..lineTo(w * 0.30, h * 1.02)
      ..lineTo(w * 0.62, h * 1.02)
      ..lineTo(w * 1.04, h * 0.86)
      ..close();
    canvas.drawPath(low, Paint()..color = const Color(0x14E6171F));

    if (wedge) {
      final corner = Path()
        ..moveTo(w * 1.02, -h * 0.01)
        ..lineTo(w * 0.60, -h * 0.01)
        ..lineTo(w * 1.02, h * 0.30)
        ..close();
      canvas.drawPath(
        corner,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppColors.red, Color(0xFF7A0A10)],
          ).createShader(rect),
      );
    }
  }

  @override
  bool shouldRepaint(_BackdropPainter oldDelegate) => oldDelegate.wedge != wedge;
}

/// His gym artwork behind the registration steps and the success screen: a dark
/// rack with red light, anchored to the bottom edge. The upper half of the file is
/// almost empty, which is exactly where the header and the form sit, so the image
/// is never centred and never stretched.
class GymBackdrop extends StatelessWidget {
  const GymBackdrop({super.key});

  /// Height / width of `assets/images/gym_bg.jpg` (789x1600).
  static const double _aspect = 1600 / 789;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    return Positioned(
      left: 0,
      right: 0,
      bottom: 0,
      height: width * _aspect,
      child: IgnorePointer(
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Dimmed, not hidden: his rack still reads, the form stays legible.
            Opacity(
              opacity: 0.55,
              child: Image.asset(
                'assets/images/gym_bg.jpg',
                fit: BoxFit.fitWidth,
                alignment: Alignment.bottomCenter,
              ),
            ),
            // The minimum scrim that keeps body text and the pill readable over
            // the bright red light in the middle of his artwork.
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [AppColors.scrimMedium, Color(0x4D050505), AppColors.scrimMedium],
                  stops: [0, 0.45, 1],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The success mark: a glowing red ring, a white tick, and shards thrown off it.
class CoachSuccessMark extends StatelessWidget {
  const CoachSuccessMark({super.key, this.size = 150});

  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _SuccessPainter()),
    );
  }
}

class _SuccessPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.width * 0.34;

    // glow
    canvas.drawCircle(
      c,
      r * 1.5,
      Paint()
        ..shader = const RadialGradient(
          colors: [Color(0x66E6171F), Color(0x00E6171F)],
          stops: [0.55, 1],
        ).createShader(Rect.fromCircle(center: c, radius: r * 1.5)),
    );

    // inner disc
    canvas.drawCircle(c, r, Paint()..color = const Color(0xFF14080A));

    // ring
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = size.width * 0.026
        ..shader = const SweepGradient(
          colors: [AppColors.red, Color(0xFF8E0B12), AppColors.red],
        ).createShader(Rect.fromCircle(center: c, radius: r)),
    );

    // tick
    final tick = Path()
      ..moveTo(c.dx - r * 0.42, c.dy + r * 0.02)
      ..lineTo(c.dx - r * 0.10, c.dy + r * 0.34)
      ..lineTo(c.dx + r * 0.46, c.dy - r * 0.34);
    canvas.drawPath(
      tick,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = size.width * 0.062
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = Colors.white,
    );

    // shards, deterministic so the golden never drifts
    const shards = <List<double>>[
      // angle, distance, length, width, opacity, isRed
      [-0.70, 1.42, 0.17, 0.075, 1, 1],
      [-0.12, 1.68, 0.10, 0.048, 0.45, 0],
      [0.42, 1.42, 0.20, 0.082, 1, 1],
      [1.02, 1.68, 0.09, 0.044, 0.38, 0],
      [1.58, 1.42, 0.16, 0.072, 0.9, 1],
      [2.16, 1.68, 0.10, 0.046, 0.4, 0],
      [2.72, 1.42, 0.19, 0.078, 0.95, 1],
      [3.30, 1.68, 0.09, 0.042, 0.35, 0],
      [3.88, 1.42, 0.17, 0.074, 0.9, 1],
      [4.46, 1.68, 0.10, 0.046, 0.4, 0],
      [5.02, 1.42, 0.20, 0.08, 1, 1],
      [5.60, 1.68, 0.09, 0.042, 0.35, 0],
    ];
    for (final s in shards) {
      final angle = s[0];
      final dist = r * s[1];
      final len = size.width * s[2];
      final wid = size.width * s[3];
      final centre = Offset(
        c.dx + math.cos(angle) * dist,
        c.dy + math.sin(angle) * dist,
      );
      canvas.save();
      canvas.translate(centre.dx, centre.dy);
      canvas.rotate(angle + math.pi / 2 + 0.35);
      // Unchanged: the grey shards stay as they are. The success screen does
      // not mount this painter at all (it draws his coach_success_bg.jpg), and
      // he has not asked for the rays in his artwork to change, so nothing here
      // is restyled to match the reference sheet.
      final colour = s[5] == 1
          ? AppColors.red.withValues(alpha: s[4].clamp(0.0, 1.0))
          : const Color(0xFF8A8A8C).withValues(alpha: s[4].clamp(0.0, 1.0));
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset.zero, width: wid, height: len),
          Radius.circular(wid),
        ),
        Paint()..color = colour,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_SuccessPainter oldDelegate) => false;
}
