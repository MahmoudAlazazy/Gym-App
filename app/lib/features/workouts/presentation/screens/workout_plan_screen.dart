import 'package:flutter/material.dart';
import 'package:gym_app/core/ui/widgets/forward_arrow.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';
import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';

/// "PUSH DAY" workout plan — the client's own reference: a full-bleed athlete
/// photo behind the title block, then today's workout and calories burned.
class WorkoutPlanScreen extends StatelessWidget {
  const WorkoutPlanScreen({super.key});

  /// The exercise name stays Latin - it is what the coach and the client call
  /// it - and the sets and reps line speaks the app's language.
  static const _rows = <(String, int, int)>[
    ('Bench Press', 4, 10),
    ('Incline Dumbbell Press', 4, 10),
    ('Shoulder Press', 3, 12),
    ('Triceps Pushdown', 3, 12),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          // Hero: photo on the right, title block over it.
          SizedBox(
            height: 415,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Align(
                  alignment: Alignment.centerRight,
                  child: SizedBox(
                    width: 520,
                    child: Image.asset('assets/images/hero_workout_plan.jpg', fit: BoxFit.cover),
                  ),
                ),
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                      colors: [AppColors.background, AppColors.scrimStrong, Color(0x00050505)],
                      stops: [0.15, 0.5, 1],
                    ),
                  ),
                ),
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0x66050505), Color(0x00050505), AppColors.background],
                      stops: [0, 0.5, 1],
                    ),
                  ),
                ),
                SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text('F',
                                style: AppTypography.heroTitle.copyWith(
                                    fontSize: 30, color: AppColors.red)),
                            const Spacer(),
                            const Icon(Icons.menu, size: 26, color: Colors.white),
                          ],
                        ),
                        const Spacer(),
                        Text(AppLocalizations.of(context).workoutPlanTitle,
                            style: AppTypography.label.copyWith(
                                fontSize: 11,
                                letterSpacing: 1.6,
                                fontWeight: FontWeight.w700,
                                color: AppColors.red)),
                        const SizedBox(height: 8),
                        Text(AppLocalizations.of(context).pushDayTwoLines,
                            style: AppTypography.heroTitle.copyWith(
                                fontSize: 44, height: 0.88, letterSpacing: 0.5)),
                        const SizedBox(height: 16),
                        Text(AppLocalizations.of(context).focusWord,
                            style: AppTypography.subtitle.copyWith(
                                fontSize: 11, letterSpacing: 1.4, color: AppColors.textDim)),
                        const SizedBox(height: 6),
                        Text(AppLocalizations.of(context).focusChestShouldersTriceps,
                            style: AppTypography.sectionTitle.copyWith(
                                fontSize: 13, height: 1.3, letterSpacing: 0.5)),
                        const SizedBox(height: 16),
                        SizedBox(
                          height: 36,
                          child: ElevatedButton(
                            onPressed: () {},
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.red,
                              elevation: 0,
                              padding: const EdgeInsets.symmetric(horizontal: 18),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10)),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(AppLocalizations.of(context).viewPlan,
                                    style: AppTypography.label.copyWith(
                                        fontSize: 12.5,
                                        letterSpacing: 0.8,
                                        fontWeight: FontWeight.w700)),
                                const SizedBox(width: 8),
                                const ForwardArrow( size: 16, color: Colors.white),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            for (var i = 0; i < 3; i++) ...[
                              Container(
                                width: i == 0 ? 7 : 5,
                                height: i == 0 ? 7 : 5,
                                decoration: BoxDecoration(
                                  color: i == 0 ? AppColors.red : AppColors.borderSoft,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              if (i != 2) const SizedBox(width: 6),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
              child: Column(
                children: [
                  _card(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(AppLocalizations.of(context).todayWorkoutCaps,
                            style: AppTypography.label.copyWith(
                                fontSize: 11,
                                letterSpacing: 1.4,
                                fontWeight: FontWeight.w700,
                                color: AppColors.red)),
                        const SizedBox(height: 12),
                        for (var i = 0; i < _rows.length; i++) ...[
                          _row(_rows[i].$1, AppLocalizations.of(context).setsByReps(_rows[i].$2, _rows[i].$3)),
                          if (i != _rows.length - 1) const SizedBox(height: 16),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  _card(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(AppLocalizations.of(context).caloriesBurned,
                                style: AppTypography.subtitle.copyWith(
                                    fontSize: 10.5, letterSpacing: 1.2, color: AppColors.textSecondary)),
                            const SizedBox(height: 4),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.baseline,
                              textBaseline: TextBaseline.alphabetic,
                              children: [
                                Text('520',
                                    style: AppTypography.title.copyWith(
                                        fontSize: 30, letterSpacing: -0.5)),
                                const SizedBox(width: 5),
                                Text(AppLocalizations.of(context).kcalUnit,
                                    style: AppTypography.label.copyWith(
                                        fontSize: 12, color: AppColors.red)),
                              ],
                            ),
                          ],
                        ),
                        const Spacer(),
                        SizedBox(
                          width: 140,
                          height: 46,
                          child: CustomPaint(painter: _SparklinePainter()),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _card({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.hairline),
      ),
      child: child,
    );
  }

  Widget _row(String name, String sets) {
    return Row(
      children: [
        const Icon(Icons.accessibility_new, size: 18, color: Colors.white),
        const SizedBox(width: 12),
        Expanded(
          child: Text(name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.label.copyWith(
                  fontSize: 11.5, fontWeight: FontWeight.w700, letterSpacing: 0.2)),
        ),
        const SizedBox(width: 10),
        Text(sets,
            maxLines: 1,
            overflow: TextOverflow.clip,
            style: AppTypography.subtitle.copyWith(
                fontSize: 10.5, letterSpacing: 0.3, color: AppColors.textSecondary)),
      ],
    );
  }
}

class _SparklinePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    const points = [0.55, 0.7, 0.45, 0.6, 0.35, 0.4, 0.2, 0.25, 0.08];
    final path = Path();
    for (var i = 0; i < points.length; i++) {
      final x = size.width * i / (points.length - 1);
      final y = size.height * points[i];
      i == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = AppColors.red
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
