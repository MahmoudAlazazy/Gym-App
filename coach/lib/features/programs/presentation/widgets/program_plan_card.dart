import 'package:flutter/material.dart';

import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../../sessions/presentation/widgets/assign_sheet.dart';
import '../../domain/training_program.dart';

/// A program carries no picture of its own, so the card borrows one of the app's
/// own gym photographs, chosen from the program's id so it stays put.
String programCardArtwork(TrainingProgram program) {
  const artwork = <String>[
    'assets/images/gym_bg.jpg',
    'assets/images/coach_hero.jpg',
    'assets/images/coach_card.jpg',
    'assets/images/coach_bg.png',
  ];
  return artwork[program.id.hashCode.abs() % artwork.length];
}

/// The body of one program's card: its picture down the left edge, its name and
/// numbers, and the menu that edits or assigns it.
class ProgramPlanCardBody extends StatelessWidget {
  const ProgramPlanCardBody({
    super.key,
    required this.program,
    required this.onEdit,
  });

  final TrainingProgram program;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    // The picture is a panel down the card's left edge, not a thumbnail sitting
    // inside the padding: it runs the full height of the card, touches the
    // border, and the card's own radius rounds it.
    return IntrinsicHeight(
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.hairline),
        ),
        clipBehavior: Clip.antiAlias,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              width: 104,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.asset(programCardArtwork(program), fit: BoxFit.cover),
                  PositionedDirectional(
                      start: 6,
                      top: 6,
                      child: ProgramPlanStatusPill(isActive: program.isActive)),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ScriptText(
                      program.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.title
                          .copyWith(fontSize: 15, height: 1.25),
                    ),
                    if ((program.goal ?? '').trim().isNotEmpty) ...[
                      const SizedBox(height: 5),
                      ScriptText(
                        program.goal!,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.caption.copyWith(
                          fontSize: 11.5,
                          height: 1.35,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),
                    _meta(l.plansWeeks(program.weeks),
                        Icons.calendar_today_rounded),
                    const SizedBox(height: 6),
                    _meta(l.plansDaysPerWeek(program.daysPerWeek),
                        Icons.fitness_center_rounded),
                    const SizedBox(height: 6),
                    _meta(l.plansAssignedTo(program.assignedClients),
                        Icons.groups_2_outlined),
                  ],
                ),
              ),
            ),
            PopupMenuButton<String>(
              tooltip: '',
              color: AppColors.surfaceAlt,
              padding: EdgeInsets.zero,
              icon: const Padding(
                padding: EdgeInsets.only(top: 2),
                child: Icon(Icons.more_vert_rounded,
                    size: 19, color: AppColors.textSecondary),
              ),
              onSelected: (value) {
                if (value == 'edit') onEdit();
                if (value == 'assign') AssignSheet.show(context);
              },
              itemBuilder: (context) => [
                PopupMenuItem<String>(
                  value: 'edit',
                  child: ScriptText(l.plansEdit,
                      style: AppTypography.bodyText.copyWith(fontSize: 13)),
                ),
                PopupMenuItem<String>(
                  value: 'assign',
                  child: ScriptText(l.plansAssign,
                      style: AppTypography.bodyText.copyWith(fontSize: 13)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _meta(String text, IconData icon) {
    return Row(
      children: [
        Icon(icon, size: 13, color: AppColors.textDim),
        const SizedBox(width: 7),
        Expanded(
          child: ScriptText(
            text,
            maxLines: 2,
            style: AppTypography.caption
                .copyWith(fontSize: 11.5, color: AppColors.textSecondary),
          ),
        ),
      ],
    );
  }
}

/// Whether the program is running or finished, on the card's picture.
class ProgramPlanStatusPill extends StatelessWidget {
  const ProgramPlanStatusPill({super.key, required this.isActive});

  final bool isActive;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final color = isActive ? AppColors.greenBright : AppColors.textSecondary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3.5),
      decoration: BoxDecoration(
        color: AppColors.background.withValues(alpha: 0.82),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(isActive ? Icons.check_circle_rounded : Icons.block_rounded,
              size: 11, color: color),
          const SizedBox(width: 4),
          Text(
            isActive ? l.plansFilterActive : l.plansFilterExpired,
            style: AppTypography.label.copyWith(fontSize: 9.5, color: color),
          ),
        ],
      ),
    );
  }
}
