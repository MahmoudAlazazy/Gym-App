import 'package:flutter/material.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';
import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/app_chip.dart';
import '../../../../core/ui/widgets/screen_header.dart';

/// Reference: "PUSH DAY" session detail - centred title, coach line, muscle
/// chips, the hero photo, the exercise rows with a demo clip each, and the
/// Start workout action pinned at the bottom.
class PushDayScreen extends StatelessWidget {
  const PushDayScreen({super.key});

  static const List<String> _muscles = ['Chest', 'Shoulders', 'Triceps'];

  /// Name, sets, reps, demo clip. The sets line is built by the localisation so
  /// it reads "4 جولات × 10 تكرار" instead of the bidi-mangled "x 10 4".
  static const List<(String, int, int, String)> _exercises = [
    ('Bench Press', 4, 10, 'assets/images/ex1.jpg'),
    ('Incline Dumbbell Press', 4, 10, 'assets/images/ex2.jpg'),
    ('Shoulder Press', 3, 12, 'assets/images/ex3.jpg'),
    ('Triceps Pushdown', 4, 12, 'assets/images/ex4.jpg'),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 44, 16, 12),
                child: Column(
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        BackChevron(onTap: () => Navigator.of(context).maybePop()),
                        const SizedBox(width: 8),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(AppLocalizations.of(context).pushDayTitle,
                                style: AppTypography.screenTitle.copyWith(fontSize: 30, height: 0.95)),
                            const SizedBox(height: 5),
                            Text(AppLocalizations.of(context).coachLine('Ahmed Khaled'),
                                style: AppTypography.subtitle.copyWith(fontSize: 12.5)),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        for (var i = 0; i < _muscles.length; i++) ...[
                          // Muscle tags, not buttons: they name the session,
                          // they do not filter anything.
                          AppChip(label: _muscles[i], accent: true),
                          if (i != _muscles.length - 1) const SizedBox(width: 10),
                        ],
                      ],
                    ),
                    const SizedBox(height: 16),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(18),
                      child: Image.asset(
                        'assets/images/hero_push.jpg',
                        width: double.infinity,
                        height: 196,
                        fit: BoxFit.cover,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Container(
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: AppColors.hairline),
                      ),
                      child: Column(
                        children: [
                          for (var i = 0; i < _exercises.length; i++) ...[
                            _row(
                              title: _exercises[i].$1,
                              meta: AppLocalizations.of(context)
                                  .setsByReps(_exercises[i].$2, _exercises[i].$3),
                              asset: _exercises[i].$4,
                            ),
                            if (i != _exercises.length - 1)
                              const Divider(color: AppColors.hairline, height: 1),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
              child: SizedBox(
                height: 46,
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {},
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.red,
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: Text(AppLocalizations.of(context).startWorkout,
                      style: AppTypography.label.copyWith(fontSize: 16, fontWeight: FontWeight.w700)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _row({required String title, required String meta, required String asset}) {
    return SizedBox(
      height: 66,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(11),
              child: Image.asset(asset, width: 48, height: 48, fit: BoxFit.cover),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.title.copyWith(fontSize: 14, letterSpacing: -0.2)),
                  const SizedBox(height: 2),
                  Text(meta, style: AppTypography.subtitle.copyWith(fontSize: 12)),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              width: 34,
              height: 34,
              decoration: const BoxDecoration(color: AppColors.red, shape: BoxShape.circle),
              child: const Icon(Icons.play_arrow_rounded, size: 22, color: Colors.white),
            ),
          ],
        ),
      ),
    );
  }
}
