import 'package:flutter/material.dart';

import '../../../../features/catalogue/presentation/exercise_terms.dart';
import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../domain/entities/program_summary.dart';
import 'program_terms.dart';

/// One ready-made program: the split as the title, the facts under it, and the
/// muscles it trains. The first card carries the app's red, the rest are the
/// plain dark card, exactly like the plan's "next up" card.
class ProgramCard extends StatelessWidget {
  const ProgramCard({super.key, required this.program, this.first = false});

  final ProgramSummary program;
  final bool first;

  @override
  Widget build(BuildContext context) {
    final facts = programFacts(context, program);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 15, 16, 15),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
            color: first ? const Color(0x33E6171F) : AppColors.hairline),
        color: first ? null : AppColors.surface,
        gradient: first
            ? const LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: [
                  Color(0xFF7A1216),
                  Color(0xFF3A0C0E),
                  AppColors.surfaceDeep
                ],
                stops: [0, 0.55, 1],
              )
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(program.split,
              style: AppTypography.title
                  .copyWith(fontSize: 20, letterSpacing: -0.3)),
          if (facts.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(facts,
                style: AppTypography.subtitle.copyWith(
                    fontSize: 13,
                    color: first
                        ? const Color(0xFFE8D6D6)
                        : AppColors.textSecondary)),
          ],
          if (program.muscles.isNotEmpty) ...[
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final slug in program.muscles)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: const Color(0x26FFFFFF),
                      borderRadius: BorderRadius.circular(7),
                    ),
                    // The catalogue's body-part codes in the reader's words:
                    // 'upper legs' is الفخذ, not 'upper legs'.
                    child: Text(
                        bodyPartName(AppLocalizations.of(context), slug),
                        style: AppTypography.caption.copyWith(
                            fontSize: 11, color: const Color(0xFFF3E4E4))),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
