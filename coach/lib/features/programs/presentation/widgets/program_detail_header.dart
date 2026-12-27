import 'package:flutter/material.dart';

import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/screen_header.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../domain/training_program.dart';
import '../../../sessions/presentation/widgets/assign_sheet.dart';

/// A program has no picture of its own, so the cover borrows one of the app's
/// own photographs, chosen from the id so it stays put between visits.
String programArtwork(TrainingProgram program) {
  const artwork = <String>[
    'assets/images/gym_bg.jpg',
    'assets/images/coach_hero.jpg',
    'assets/images/coach_card.jpg',
    'assets/images/coach_bg.png',
  ];
  return artwork[program.id.hashCode.abs() % artwork.length];
}

/// The program's cover: its photograph, its status, its name, and the week of it
/// being looked at.
class ProgramDetailCover extends StatelessWidget {
  const ProgramDetailCover({
    super.key,
    required this.program,
    required this.week,
    required this.onEdit,
  });

  final TrainingProgram program;
  final int week;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return SizedBox(
      height: 168,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(programArtwork(program), fit: BoxFit.cover),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0x88050505),
                  Color(0x44050505),
                  Color(0xE6050505),
                  Color(0xFF050505)
                ],
                stops: [0, 0.35, 0.85, 1],
              ),
            ),
          ),
          Positioned(
            top: 8,
            left: 8,
            right: 8,
            child: Row(
              children: [
                BackChevron(onTap: () => Navigator.of(context).maybePop()),
                const Spacer(),
                IconButton(
                  tooltip: l.plansSortTooltip,
                  onPressed: onEdit,
                  icon: const Icon(Icons.more_horiz_rounded,
                      size: 22, color: AppColors.textPrimary),
                ),
              ],
            ),
          ),
          Positioned(
            left: 16,
            right: 16,
            bottom: 12,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    ProgramStatusPill(isActive: program.isActive),
                    const SizedBox(width: 8),
                    // The pill is a fixed width; the line beside it is not, and
                    // at a narrow phone it ran 39 pixels past the edge.
                    Flexible(
                      child: ScriptText(
                        '${l.plansWeeks(program.weeks)} · ${l.plansDaysPerWeek(program.daysPerWeek)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.caption.copyWith(
                            fontSize: 10.5,
                            color: AppColors.textSecondary),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ScriptText(
                  program.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.screenTitleUpright
                      .copyWith(fontSize: 22, height: 1.08),
                ),
                const SizedBox(height: 6),
                ScriptText(
                  l.weekOfProgram(week, program.weeks),
                  style: AppTypography.caption
                      .copyWith(fontSize: 11, color: AppColors.textDim),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Whether the program is running or finished.
class ProgramStatusPill extends StatelessWidget {
  const ProgramStatusPill({super.key, required this.isActive});

  final bool isActive;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final color = isActive ? AppColors.greenBright : AppColors.textSecondary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.background.withValues(alpha: 0.75),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(isActive ? Icons.check_circle_rounded : Icons.block_rounded,
              size: 11, color: color),
          const SizedBox(width: 5),
          Text(
            isActive ? l.plansFilterActive : l.plansFilterExpired,
            style: AppTypography.label.copyWith(fontSize: 9.5, color: color),
          ),
        ],
      ),
    );
  }
}

/// The bar under the program: who it is assigned to, and the two things a coach
/// does with it.
class ProgramDetailFooter extends StatelessWidget {
  const ProgramDetailFooter({
    super.key,
    required this.program,
    required this.onEdit,
  });

  final TrainingProgram program;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
      decoration: const BoxDecoration(
        color: AppColors.background,
        border: Border(top: BorderSide(color: AppColors.hairline, width: 1)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${program.assignedClients}',
                  style: AppTypography.stat
                      .copyWith(fontSize: 16, color: AppColors.textPrimary),
                ),
                const SizedBox(height: 3),
                ScriptText(
                  l.plansAssignedTo(program.assignedClients),
                  maxLines: 2,
                  style: AppTypography.caption.copyWith(
                      fontSize: 9.5, color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
          // The two buttons and the count share one row. At a narrow phone the
          // labels ran 63 pixels past the edge, so each button can shrink and
          // its label scales down instead of overflowing.
          Flexible(
            child: GestureDetector(
              onTap: () => AssignSheet.show(context),
              child: Container(
                height: 40,
                padding: const EdgeInsets.symmetric(horizontal: 15),
                decoration: BoxDecoration(
                    color: AppColors.red,
                    borderRadius: BorderRadius.circular(12)),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.add_rounded, size: 16, color: Colors.white),
                    const SizedBox(width: 6),
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          l.programAssignClient,
                          style: AppTypography.label
                              .copyWith(fontSize: 11.5, color: Colors.white),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 9),
          Flexible(
            child: GestureDetector(
              onTap: onEdit,
              child: Container(
                height: 40,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  color: AppColors.surfaceAlt,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.hairlineStrong),
                ),
                child: Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      l.programEdit,
                      style: AppTypography.label.copyWith(
                          fontSize: 11.5, color: AppColors.textPrimary),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
