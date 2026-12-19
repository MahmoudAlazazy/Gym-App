import 'package:flutter/material.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';
import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../domain/entities/goal_profile.dart';
import '../goal_profile_controller.dart';
import '../widgets/questionnaire_scaffold.dart';

/// "Your Fitness Goal" — his reference, step 2, with weight, height and age
/// on the same screen as the goal tiles.
class GoalScreen extends StatefulWidget {
  const GoalScreen({super.key, this.controller, this.onNext});

  final GoalProfileController? controller;

  /// Called once the step is saved (or, with no backend, once the person has
  /// answered). The flow moves on; the screen does not know where to.
  final VoidCallback? onNext;

  @override
  State<GoalScreen> createState() => _GoalScreenState();
}

class _GoalScreenState extends State<GoalScreen> {
  int _selected = 0;
  final _weight = TextEditingController();
  final _height = TextEditingController();
  final _age = TextEditingController();
  String? _problem;

  @override
  void initState() {
    super.initState();
    final answers = widget.controller?.answers;
    if (answers != null) {
      final goal = answers.goal;
      final index = goal == null ? -1 : _goalValues.indexOf(goal);
      if (index >= 0) _selected = index;
      if (answers.weightKg != null) _weight.text = _trim(answers.weightKg!);
      if (answers.heightCm != null) _height.text = _trim(answers.heightCm!);
      if (answers.age != null) _age.text = '${answers.age}';
    }
  }

  static String _trim(double v) =>
      v == v.roundToDouble() ? '${v.toInt()}' : '$v';

  static const _goalValues = <FitnessGoal>[
    FitnessGoal.loseWeight,
    FitnessGoal.buildMuscle,
    FitnessGoal.getInShape,
    FitnessGoal.generalFitness,
  ];

  @override
  void dispose() {
    _weight.dispose();
    _height.dispose();
    _age.dispose();
    super.dispose();
  }

  Future<void> _next() async {
    final t = AppLocalizations.of(context);
    final weight = double.tryParse(_weight.text.replaceAll(',', '.'));
    final height = double.tryParse(_height.text.replaceAll(',', '.'));
    final age = int.tryParse(_age.text);
    if (weight == null || weight < 25 || weight > 300) {
      setState(() => _problem = t.enterWeight);
      return;
    }
    if (height == null || height < 100 || height > 250) {
      setState(() => _problem = t.enterHeight);
      return;
    }
    if (age == null || age < 12 || age > 100) {
      setState(() => _problem = t.enterAge);
      return;
    }
    setState(() => _problem = null);

    final step = GoalAnswers(
      goal: _goalValues[_selected],
      weightKg: weight,
      heightCm: height,
      age: age,
    );
    final controller = widget.controller;
    if (controller != null) {
      final ok = await controller.saveStep(step);
      if (!mounted) return;
      if (!ok) {
        setState(() => _problem = t.saveFailed);
        return;
      }
    }
    widget.onNext?.call();
  }

  static const _goalIcons = <IconData>[
    Icons.local_fire_department_outlined,
    Icons.fitness_center,
    Icons.bolt_outlined,
    Icons.favorite_border,
  ];

  /// The four goal names in the app's language, in the same order as
  /// [_goalValues].
  List<String> _goalLabels(AppLocalizations l) => [
        l.goalLoseWeight,
        l.goalBuildMuscle,
        l.goalGetFit,
        l.goalStayHealthy,
      ];

  @override
  Widget build(BuildContext context) {
    return QuestionnaireScaffold(
      step: 2,
      title: AppLocalizations.of(context).goalTitle,
      subtitle: AppLocalizations.of(context).goalSubtitle,
      actionLabel: AppLocalizations.of(context).nextWord,
      onAction: _next,
      child: Column(
        children: [
          for (var row = 0; row < 2; row++) ...[
            Row(
              children: [
                for (var col = 0; col < 2; col++) ...[
                  Expanded(
                    child: ChoiceTile(
                      label: _goalLabels(
                          AppLocalizations.of(context))[row * 2 + col],
                      icon: _goalIcons[row * 2 + col],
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
          if (_problem != null) ...[
            const SizedBox(height: 10),
            Text(_problem!,
                style: AppTypography.caption
                    .copyWith(fontSize: 12, color: AppColors.red)),
          ],
          const SizedBox(height: 22),
          QField(
            icon: Icons.monitor_weight_outlined,
            hint: AppLocalizations.of(context).weightKgLabel,
            keyboard: TextInputType.number,
            controller: _weight,
            trailing: Text(AppLocalizations.of(context).egWeight,
                style: const TextStyle(fontSize: 12, color: AppColors.textDim)),
          ),
          const SizedBox(height: 12),
          QField(
            icon: Icons.straighten,
            hint: AppLocalizations.of(context).heightCmLabel,
            keyboard: TextInputType.number,
            controller: _height,
            trailing: Text(AppLocalizations.of(context).egHeight,
                style: const TextStyle(fontSize: 12, color: AppColors.textDim)),
          ),
          const SizedBox(height: 12),
          QField(
            icon: Icons.cake_outlined,
            hint: AppLocalizations.of(context).ageLabel,
            keyboard: TextInputType.number,
            controller: _age,
            trailing: Text(AppLocalizations.of(context).egAge,
                style: const TextStyle(fontSize: 12, color: AppColors.textDim)),
          ),
        ],
      ),
    );
  }
}
