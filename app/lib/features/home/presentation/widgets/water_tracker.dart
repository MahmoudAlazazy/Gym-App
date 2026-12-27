import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/ui/theme/app_colors.dart';
import '../../data/api_water_repository.dart';
import '../../domain/water_reminders.dart';
import '../../domain/water_day.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../../../l10n/generated/app_localizations.dart';

/// Eight cups of water for the day, and what a tap on one does.
///
/// The number is what he actually drank: a cup is only drawn full when the count
/// says so, and the count is the server's. Tapping a cup fills it with water
/// running into the glass, tapping it again empties it, and the level under the
/// glass edge is the only thing that changes on the card.
class WaterTracker extends StatelessWidget {
  const WaterTracker({
    super.key,
    required this.filled,
    this.goal = 8,
    this.cupHeight = 52,
    this.onTap,
  });

  /// How many cups are drunk today.
  final int filled;
  final int goal;
  final double cupHeight;

  /// A tap on the cup at this index. Null draws the card read-only.
  final ValueChanged<int>? onTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              // Two numbers with a slash reorder in an Arabic sentence; pinned
              // left to right they read the way the glasses are counted.
              Directionality(
                textDirection: TextDirection.ltr,
                child: Text(
                  '$filled / $goal',
                  style: AppTypography.title.copyWith(
                    fontSize: 15,
                    letterSpacing: -0.2,
                    color: AppColors.red,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ScriptText(
                  l.waterCups,
                  style: AppTypography.caption
                      .copyWith(fontSize: 11.5, color: AppColors.textSecondary),
                  maxLines: 1,
                ),
              ),
              if (filled >= goal)
                ScriptText(
                  l.waterGoalReached,
                  style: AppTypography.caption.copyWith(
                      fontSize: 11.5,
                      color: AppColors.red,
                      fontWeight: FontWeight.w600),
                  maxLines: 1,
                ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (var i = 0; i < goal; i++)
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(
                        right: i == goal - 1 ? 0 : 6, left: i == 0 ? 0 : 6),
                    child: Center(
                      child: WaterCup(
                        filled: i < filled,
                        height: cupHeight,
                        onTap: onTap == null ? null : () => onTap!(i),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// One glass. Water runs into it when it fills, and back out when it empties.
class WaterCup extends StatefulWidget {
  const WaterCup({
    super.key,
    required this.filled,
    this.height = 44,
    this.onTap,
  });

  final bool filled;
  final double height;
  final VoidCallback? onTap;

  @override
  State<WaterCup> createState() => _WaterCupState();
}

class _WaterCupState extends State<WaterCup>
    with SingleTickerProviderStateMixin {
  /// The pour itself: long enough to read as water arriving, short enough that
  /// a second tap does not feel held up.
  static const Duration _pour = Duration(milliseconds: 820);

  late final AnimationController _level = AnimationController(
    vsync: this,
    duration: _pour,
    value: widget.filled ? 1 : 0,
  );

  @override
  void didUpdateWidget(WaterCup old) {
    super.didUpdateWidget(old);
    if (widget.filled == old.filled) return;
    if (widget.filled) {
      _level.forward(from: 0);
    } else {
      // Emptying is not a pour: it runs out faster than it came in.
      _level.animateTo(0,
          duration: const Duration(milliseconds: 420), curve: Curves.easeIn);
    }
  }

  @override
  void dispose() {
    _level.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final width = widget.height * 0.74;
    return GestureDetector(
      onTap: widget.onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedBuilder(
        animation: _level,
        builder: (context, _) => CustomPaint(
          size: Size(width, widget.height + 10),
          painter: _GlassPainter(level: _level.value),
        ),
      ),
    );
  }
}

/// Draws the glass, the water in it, and the stream while it fills.
class _GlassPainter extends CustomPainter {
  _GlassPainter({required this.level});

  /// 0 empty, 1 full.
  final double level;

  @override
  void paint(Canvas canvas, Size size) {
    // A little room above the rim is the stream's runway: the water starts
    // falling before it reaches the glass.
    const headroom = 8.0;
    final top = headroom;
    final bottom = size.height;
    final glassHeight = bottom - top;
    final rim = size.width;
    final inset = rim * 0.11;
    final left = (size.width - rim) / 2;
    final wall = left + inset;
    final rightWall = left + rim - inset;
    const radius = 5.0;

    final glass = Path()
      ..moveTo(left, top)
      ..lineTo(wall, bottom - radius)
      ..quadraticBezierTo(wall, bottom, wall + radius, bottom)
      ..lineTo(rightWall - radius, bottom)
      ..quadraticBezierTo(rightWall, bottom, rightWall, bottom - radius)
      ..lineTo(left + rim, top);

    final curve = Curves.easeInOutCubic.transform(level);

    if (curve > 0.001) {
      // A full glass still shows its rim: the water stops just under it.
      final surface = bottom - glassHeight * 0.9 * curve;
      canvas.save();
      canvas.clipPath(glass);
      final water = Path()..moveTo(left, surface);
      // A shallow wave that settles as the glass fills, so the surface is
      // never a dead straight line.
      final amplitude = 1.6 * (1 - curve) + 0.5;
      final phase = curve * math.pi * 3;
      for (var x = 0.0; x <= rim; x += 2) {
        water.lineTo(left + x,
            surface + math.sin((x / rim) * math.pi * 2 + phase) * amplitude);
      }
      water
        ..lineTo(left + rim, bottom)
        ..lineTo(left, bottom)
        ..close();
      canvas.drawPath(
        water,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            // Water is blue, not the app's red: the red belongs to the count
            // and to the goal, and the liquid has to read as water at a glance.
            colors: [Color(0xD96FD3F7), Color(0xE61B6FA8)],
          ).createShader(Rect.fromLTRB(left, surface, left + rim, bottom)),
      );
      // A lit edge on the surface: what makes it read as liquid.
      canvas.drawLine(
        Offset(wall, surface + 1),
        Offset(rightWall, surface + 1),
        Paint()
          ..strokeWidth = 1.2
          ..color = const Color(0x88FFFFFF),
      );
      canvas.restore();

      // While it fills, water is still arriving: a stream from above and the
      // splash where it lands.
      if (level > 0.02 && level < 0.94) {
        final cx = left + rim / 2;
        canvas.drawLine(
          Offset(cx, 1),
          Offset(cx, surface + 3),
          Paint()
            ..strokeWidth = 3.0
            ..strokeCap = StrokeCap.round
            ..color = const Color(0xE68AD9FF),
        );
        canvas.drawCircle(Offset(cx, surface + 1), 2.2,
            Paint()..color = const Color(0xCCFFFFFF));
      }
    }

    // The glass is drawn last, so its edge stays visible over the water.
    canvas.drawPath(
      glass,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round
        ..color = level > 0.02 ? const Color(0x59FFFFFF) : AppColors.textDim,
    );
    // The rim: one short line, which is what tells the eye it is a glass and
    // not a bar.
    canvas.drawLine(
      Offset(left, top),
      Offset(left + rim, top),
      Paint()
        ..strokeWidth = 1.4
        ..strokeCap = StrokeCap.round
        ..color = level > 0.02 ? const Color(0x8AFFFFFF) : AppColors.textDim,
    );
  }

  @override
  bool shouldRepaint(_GlassPainter old) => old.level != level;
}

/// The card as the home screen uses it: it reads today's count, writes every
/// tap, and never shows a number it has not heard back from the server.
class WaterTrackerCard extends StatefulWidget {
  const WaterTrackerCard({super.key, this.repository, this.reminder});

  /// Null in the demo build, where there is no API to read or write.
  final ApiWaterRepository? repository;

  /// The phone's own water reminders, re-armed with every count that comes back
  /// from the server so a finished day drops the rest of its nudges.
  final WaterReminders? reminder;

  @override
  State<WaterTrackerCard> createState() => _WaterTrackerCardState();
}

class _WaterTrackerCardState extends State<WaterTrackerCard> {
  WaterDay? _day;
  bool _saving = false;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final repository = widget.repository;
    if (repository == null) return;
    try {
      final day = await repository.read();
      if (!mounted) return;
      setState(() {
        _day = day;
        _failed = false;
      });
      // The first run asks for the permission the reminders need, so the phone
      // is ready before the first cup is tapped.
      await widget.reminder?.askOnFirstRun().catchError((Object _) => false);
      if (!mounted) return;
      _arm(day);
    } catch (_) {
      if (!mounted) return;
      setState(() => _failed = true);
    }
  }

  /// A tap fills up to the cup he touched, or empties back to it: the cup he
  /// touched is the last one he is saying he drank, and the one before it if he
  /// touched a full one.
  Future<void> _tap(int index) async {
    final repository = widget.repository;
    final day = _day;
    if (repository == null || day == null || _saving) return;
    final next = index + 1 <= day.cups ? index : index + 1;
    if (next == day.cups) return;
    setState(() {
      _day = day.withCups(next);
      _saving = true;
      _failed = false;
    });
    try {
      final saved = await repository.setCups(next);
      if (!mounted) return;
      setState(() {
        _day = saved;
        _saving = false;
      });
      _arm(saved);
    } catch (_) {
      if (!mounted) return;
      // The number goes back to what the server last said: a cup that was never
      // saved must not stay on the screen looking drunk.
      setState(() {
        _day = day;
        _saving = false;
        _failed = true;
      });
    }
  }

  /// Re-arms the reminders for this count. A failure here is not a reason to
  /// take the card down: the water is already saved, and the reminders are the
  /// phone's own business.
  void _arm(WaterDay day) {
    final reminder = widget.reminder;
    if (reminder == null) return;
    Future<void> run() async {
      // No permission question here: it is asked once, on the first run after
      // the install, and never again after a refusal. The schedule is armed
      // either way, so turning notifications back on in the phone's settings
      // makes the reminders work without waiting for another tap.
      await reminder.sync(cups: day.cups, goal: day.goal);
    }

    run().catchError((Object _) {});
  }

  @override
  Widget build(BuildContext context) {
    if (widget.repository == null) return const SizedBox.shrink();
    final day = _day;
    final l = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        WaterTracker(
          filled: day?.cups ?? 0,
          goal: day?.goal ?? 8,
          onTap: day == null ? null : _tap,
        ),
        if (_failed)
          Padding(
            padding: const EdgeInsets.only(top: 6, left: 2),
            child: ScriptText(
              l.waterSaveFailed,
              style: AppTypography.caption
                  .copyWith(fontSize: 11.5, color: AppColors.gold),
              maxLines: 2,
            ),
          ),
      ],
    );
  }
}
