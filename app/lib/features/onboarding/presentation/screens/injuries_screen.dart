import 'package:flutter/material.dart';

import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../widgets/questionnaire_scaffold.dart';

/// "Any Injuries or Preferred Time?" — step 5. The parent message described
/// this screen's two optional rows but no reference image came with it, so the
/// layout below is mine, drawn in his language.
class InjuriesScreen extends StatelessWidget {
  const InjuriesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const QuestionnaireScaffold(
      step: 5,
      title: 'Any Injuries or Preferred Time?',
      subtitle: 'Let us know if you have any.',
      actionLabel: 'Finish',
      child: Column(
        children: [
          _OptionalRow(
            icon: Icons.health_and_safety_outlined,
            label: 'Any injury or medical condition?',
          ),
          SizedBox(height: 12),
          _OptionalRow(
            icon: Icons.schedule,
            label: 'Preferred workout time',
          ),
        ],
      ),
    );
  }
}

class _OptionalRow extends StatelessWidget {
  const _OptionalRow({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 74,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: AppColors.surfaceDeep,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.hairline),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: const BoxDecoration(color: AppColors.surfaceCard, shape: BoxShape.circle),
            child: Icon(icon, size: 19, color: Colors.white),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.label.copyWith(fontSize: 13.5, height: 1.25)),
          ),
          const SizedBox(width: 8),
          Text('Optional', style: AppTypography.subtitle.copyWith(fontSize: 12)),
          const SizedBox(width: 4),
          const Icon(Icons.chevron_right, size: 20, color: AppColors.textDim),
        ],
      ),
    );
  }
}
