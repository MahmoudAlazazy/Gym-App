import 'package:flutter/material.dart';

import '../../../../../core/ui/theme/app_colors.dart';

/// The four marks the filter sheet draws, at the sizes and weights his
/// reference uses: three bars for a level, and the kit itself for equipment.
///
/// The ink is the app's own: the sheet is the app's dark surface now, not the
/// light one from the reference, so the marks are drawn in its text colour and
/// a hollow bar is filled with the tile it sits on.
const Color kFilterInk = AppColors.textPrimary;
const Color kFilterTile = AppColors.surface;

class LevelBars extends StatelessWidget {
  const LevelBars({super.key, required this.filled});
  final int filled;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 19,
        height: 18,
        child: CustomPaint(painter: _LevelPainter(filled)),
      );
}

class _LevelPainter extends CustomPainter {
  _LevelPainter(this.filled);
  final int filled;

  @override
  void paint(Canvas canvas, Size size) {
    const heights = [9.7, 14.3, 18.0];
    const w = 5.0;
    for (var i = 0; i < 3; i++) {
      final left = i * (w + 2);
      final top = size.height - heights[i];
      final r = RRect.fromRectAndRadius(
          Rect.fromLTWH(left, top, w, heights[i]), const Radius.circular(1.5));
      canvas.drawRRect(r, Paint()..color = kFilterInk);
      if (i >= filled) {
        canvas.drawRRect(
            RRect.fromRectAndRadius(
                Rect.fromLTWH(
                    left + 1.35, top + 1.35, w - 2.7, heights[i] - 2.7),
                const Radius.circular(0.9)),
            Paint()..color = kFilterTile);
      }
    }
  }

  @override
  bool shouldRepaint(_LevelPainter old) => old.filled != filled;
}

Paint _line() => Paint()
  ..color = kFilterInk
  ..style = PaintingStyle.stroke
  ..strokeWidth = 1.35
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round;

class KitIcon extends StatelessWidget {
  const KitIcon(this.kind, {super.key});

  /// 'none', 'dumbbell' or 'gym'.
  final String kind;

  @override
  Widget build(BuildContext context) {
    final (w, h) = switch (kind) {
      'dumbbell' => (21.3, 12.0),
      'gym' => (19.3, 21.3),
      _ => (16.7, 21.3),
    };
    return SizedBox(
      width: w,
      height: h,
      child: CustomPaint(painter: _KitPainter(kind)),
    );
  }
}

class _KitPainter extends CustomPainter {
  _KitPainter(this.kind);
  final String kind;

  @override
  void paint(Canvas canvas, Size size) {
    final p = _line();
    switch (kind) {
      case 'dumbbell':
        for (final rect in const [
          Rect.fromLTWH(2.9, 0.7, 4.4, 10.6),
          Rect.fromLTWH(13.9, 0.7, 4.4, 10.6),
          Rect.fromLTWH(0.7, 3.1, 2.7, 5.9),
          Rect.fromLTWH(17.8, 3.1, 2.7, 5.9),
        ]) {
          canvas.drawRRect(
              RRect.fromRectAndRadius(rect, const Radius.circular(1.2)), p);
        }
        canvas.drawLine(
            const Offset(7.4, 6.0),
            const Offset(13.8, 6.0),
            Paint()
              ..color = kFilterInk
              ..strokeWidth = 2.1);
      case 'gym':
        canvas.drawLine(const Offset(9.6, 0.2), const Offset(9.6, 1.6), p);
        canvas.drawRRect(
            RRect.fromRectAndRadius(const Rect.fromLTWH(6.2, 2.6, 6.9, 1.9),
                const Radius.circular(0.9)),
            p);
        canvas.drawLine(const Offset(1.4, 4.5), const Offset(17.9, 4.5), p);
        canvas.drawLine(const Offset(1.4, 4.5), const Offset(0.5, 7.2), p);
        canvas.drawLine(const Offset(17.9, 4.5), const Offset(18.8, 7.2), p);
        canvas.drawLine(const Offset(6.4, 4.5), const Offset(6.4, 13.4), p);
        canvas.drawLine(const Offset(12.9, 4.5), const Offset(12.9, 13.4), p);
        canvas.drawRRect(
            RRect.fromRectAndRadius(const Rect.fromLTWH(4.7, 13.6, 10.0, 3.6),
                const Radius.circular(1.8)),
            p);
        canvas.drawLine(const Offset(6.4, 17.2), const Offset(6.4, 19.9), p);
        canvas.drawLine(const Offset(12.9, 17.2), const Offset(12.9, 19.9), p);
        canvas.drawLine(const Offset(2.8, 20.9), const Offset(18.3, 20.9), p);
      default:
        canvas.drawCircle(const Offset(8.3, 2.9), 2.5, p);
        final shoulders = Path()
          ..moveTo(0.9, 11.6)
          ..cubicTo(1.9, 8.6, 3.4, 6.9, 5.6, 6.9)
          ..lineTo(11.1, 6.9)
          ..cubicTo(13.3, 6.9, 14.8, 8.6, 15.8, 11.6);
        canvas.drawPath(shoulders, p);
        final legs = Path()
          ..moveTo(4.9, 9.6)
          ..lineTo(4.9, 17.4)
          ..quadraticBezierTo(4.9, 19.9, 8.2, 19.9)
          ..quadraticBezierTo(11.6, 19.9, 11.6, 17.4)
          ..lineTo(11.6, 9.6);
        canvas.drawPath(legs, p);
        canvas.drawLine(const Offset(8.2, 12.9), const Offset(8.2, 19.3), p);
    }
  }

  @override
  bool shouldRepaint(_KitPainter old) => old.kind != kind;
}

/// The goal tiles' marks: one glyph per goal word the app stores, drawn in the
/// app's icon set so they sit beside the level bars and the kit marks without
/// inventing artwork.
class GoalIcon extends StatelessWidget {
  const GoalIcon(this.goal, {super.key});

  /// 'build_muscle' | 'get_in_shape' | 'general_fitness' | 'lose_weight'.
  final String goal;

  @override
  Widget build(BuildContext context) {
    final icon = switch (goal) {
      'build_muscle' => Icons.fitness_center_rounded,
      'get_in_shape' => Icons.bolt_rounded,
      'general_fitness' => Icons.favorite_rounded,
      'lose_weight' => Icons.trending_down_rounded,
      _ => Icons.flag_rounded,
    };
    return SizedBox(
      width: 22,
      height: 20,
      child: FittedBox(
        fit: BoxFit.contain,
        child: Icon(icon, size: 20, color: kFilterInk),
      ),
    );
  }
}
