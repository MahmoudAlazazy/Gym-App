import 'package:flutter/material.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';
import '../../../../core/ui/theme/app_colors.dart';
import '../widgets/questionnaire_scaffold.dart';

/// "Your Fitness Goal" — his reference, step 2, with weight, height and age
/// on the same screen as the goal tiles.
class GoalScreen extends StatefulWidget {
  const GoalScreen({super.key});

  @override
  State<GoalScreen> createState() => _GoalScreenState();
}

class _GoalScreenState extends State<GoalScreen> {
  int _selected = 0;

  static const _goals = <(String, IconData)>[
    ('Lose Weight', Icons.local_fire_department_outlined),
    ('Build Muscle', Icons.fitness_center),
    ('Get Fit', Icons.bolt_outlined),
    ('Stay Healthy', Icons.favorite_border),
  ];

  @override
  Widget build(BuildContext context) {
    return QuestionnaireScaffold(
      step: 2,
      title: AppLocalizations.of(context).goalTitle,
      subtitle: AppLocalizations.of(context).goalSubtitle,
      actionLabel: 'Next',
      child: Column(
        children: [
          for (var row = 0; row < 2; row++) ...[
            Row(
              children: [
                for (var col = 0; col < 2; col++) ...[
                  Expanded(
                    child: ChoiceTile(
                      label: _goals[row * 2 + col].$1,
                      icon: _goals[row * 2 + col].$2,
                      selected: _selected == row * 2 + col,
                      onTap: () => setState(() => _selected = row * 2 + col),
                    ),
                  ),
                  if (col == 0) const SizedBox(width: 12),
                ],
              ],
            ),
            if (row == 0) const SizedBox(height: 12),
          ],
          const SizedBox(height: 22),
          QField(
            icon: Icons.monitor_weight_outlined,
            hint: 'Weight (kg)',
            keyboard: TextInputType.number,
            trailing: Text(AppLocalizations.of(context).egWeight, style: const TextStyle(fontSize: 12, color: AppColors.textDim)),
          ),
          const SizedBox(height: 12),
          QField(
            icon: Icons.straighten,
            hint: 'Height (cm)',
            keyboard: TextInputType.number,
            trailing: Text(AppLocalizations.of(context).egHeight, style: const TextStyle(fontSize: 12, color: AppColors.textDim)),
          ),
          const SizedBox(height: 12),
          QField(
            icon: Icons.cake_outlined,
            hint: 'Age',
            keyboard: TextInputType.number,
            trailing: Text(AppLocalizations.of(context).egAge, style: const TextStyle(fontSize: 12, color: AppColors.textDim)),
          ),
        ],
      ),
    );
  }
}
