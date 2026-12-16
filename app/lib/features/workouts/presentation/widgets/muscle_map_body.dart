import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';
import '../../../../core/ui/theme/app_colors.dart';

/// The body diagram behind the muscle map: outlines vendored as path data from
/// MuscleMap (MIT, Melih Colpan) and painted here. Nothing is a per-exercise
/// image; the highlight comes from the exercise's own muscle names.
class MuscleMapBody extends StatefulWidget {
  const MuscleMapBody({
    super.key,
    required this.side, // 'front' | 'back'
    this.primary = const {},
    this.secondary = const {},
    this.height = 320,
  });

  final String side;

  /// Muscle slugs highlighted as primary / secondary.
  final Set<String> primary;
  final Set<String> secondary;
  final double height;

  /// Parsed path data, loaded once. Null until [preload] resolves.
  static Map<String, dynamic>? data;

  /// Load the vendored path data ahead of the first frame.
  static Future<void> preload() async {
    if (data != null) return;
    final raw = await rootBundle.loadString('assets/data/muscle_paths.json');
    data = jsonDecode(raw) as Map<String, dynamic>;
  }

  /// Tests hand the data in directly.
  static void primeForTest(Map<String, dynamic> parsed) => data = parsed;

  @override
  State<MuscleMapBody> createState() => _MuscleMapBodyState();
}

class _MuscleMapBodyState extends State<MuscleMapBody> {
  @override
  void initState() {
    super.initState();
    if (MuscleMapBody.data == null) _load();
  }

  Future<void> _load() async {
    await MuscleMapBody.preload();
    if (!mounted) return;
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final data = MuscleMapBody.data;
    if (data == null) {
      // Static, not a spinner: a running animation would never settle.
      return SizedBox(
        height: widget.height,
        child: Center(
          child: Text(AppLocalizations.of(context).loadingMuscleMap,
              style: const TextStyle(color: AppColors.textDim, fontSize: 12)),
        ),
      );
    }
    final side = data[widget.side] as Map<String, dynamic>;
    final vb = (data['viewBox'] as Map<String, dynamic>)[widget.side]
        as Map<String, dynamic>;
    return SizedBox(
      height: widget.height,
      child: CustomPaint(
        painter: _BodyPainter(
          side: side,
          viewBox: Rect.fromLTWH(
            (vb['x'] as num).toDouble(),
            (vb['y'] as num).toDouble(),
            (vb['w'] as num).toDouble(),
            (vb['h'] as num).toDouble(),
          ),
          primary: widget.primary,
          secondary: widget.secondary,
        ),
        child: const SizedBox.expand(),
      ),
    );
  }
}

class _BodyPainter extends CustomPainter {
  _BodyPainter({
    required this.side,
    required this.viewBox,
    required this.primary,
    required this.secondary,
  });

  final Map<String, dynamic> side;
  final Rect viewBox;
  final Set<String> primary;
  final Set<String> secondary;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = (size.width / viewBox.width) < (size.height / viewBox.height)
        ? size.width / viewBox.width
        : size.height / viewBox.height;
    final dx = (size.width - viewBox.width * scale) / 2;
    final dy = (size.height - viewBox.height * scale) / 2;

    final fill = Paint()..style = PaintingStyle.fill;
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8
      ..color = const Color(0xFF2A2A2C);

    // Build every outline first, then paint in three passes so a highlight is
    // never covered by a neighbouring shape drawn after it.
    final neutral = <Path>[];
    final secondaryPaths = <Path>[];
    final primaryPaths = <Path>[];

    for (final entry in side.entries) {
      final slug = entry.key;
      final parts = entry.value as Map<String, dynamic>;
      final path = Path();
      for (final key in ['common', 'left', 'right']) {
        for (final poly in parts[key] as List) {
          final pairs = poly as List;
          if (pairs.length < 3) continue;
          var started = false;
          for (final p in pairs) {
            final xy = p as List;
            final px = dx + ((xy[0] as num).toDouble() - viewBox.left) * scale;
            final py = dy + ((xy[1] as num).toDouble() - viewBox.top) * scale;
            if (!started) {
              path.moveTo(px, py);
              started = true;
            } else {
              path.lineTo(px, py);
            }
          }
          path.close();
        }
      }
      if (primary.contains(slug)) {
        primaryPaths.add(path);
      } else if (secondary.contains(slug)) {
        secondaryPaths.add(path);
      } else {
        neutral.add(path);
      }
    }

    fill.color = const Color(0xFF3A3A3C);
    for (final p in neutral) {
      canvas.drawPath(p, fill);
      canvas.drawPath(p, stroke);
    }
    fill.color = AppColors.red.withOpacity(0.45);
    for (final p in secondaryPaths) {
      canvas.drawPath(p, fill);
      canvas.drawPath(p, stroke);
    }
    fill.color = AppColors.red;
    for (final p in primaryPaths) {
      canvas.drawPath(p, fill);
      canvas.drawPath(p, stroke);
    }
  }

  @override
  bool shouldRepaint(covariant _BodyPainter old) =>
      old.primary != primary || old.secondary != secondary || old.side != side;
}
