import 'package:flutter/material.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';
import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../goal_form_controller.dart';
import '../goal_profile_cubit.dart';
import '../widgets/questionnaire_scaffold.dart';

/// "Your Fitness Goal" — his reference, step 2, with weight, height and age
/// on the same screen as the goal tiles.
class GoalScreen extends StatefulWidget {
  const GoalScreen({super.key, this.controller, this.onNext});

  final GoalProfileCubit? controller;

  /// Called once the step is saved (or, with no backend, once the person has
  /// answered). The flow moves on; the screen does not know where to.
  final VoidCallback? onNext;

  @override
  State<GoalScreen> createState() => _GoalScreenState();
}

class _GoalScreenState extends State<GoalScreen> {
  late final GoalFormController _form = GoalFormController(
    cubit: widget.controller,
    goal: widget.controller?.state.answers.goal,
    weightKg: widget.controller?.state.answers.weightKg,
    heightCm: widget.controller?.state.answers.heightCm,
    age: widget.controller?.state.answers.age,
  );

  @override
  void dispose() {
    _form.dispose();
    super.dispose();
  }

  Future<void> _next() async {
    final ok = await _form.submit(AppLocalizations.of(context));
    if (!mounted) return;
    if (ok) widget.onNext?.call();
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
    return ListenableBuilder(
      listenable: _form,
      builder: (context, _) => _page(context),
    );
  }

  Widget _page(BuildContext context) {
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
                      selected: _form.selected == row * 2 + col,
                      onTap: () => _form.choose(row * 2 + col),
                    ),
                  ),
                  if (col == 0) const SizedBox(width: 12),
                ],
              ],
            ),
            if (row == 0) const SizedBox(height: 12),
          ],
          if (_form.problem != null) ...[
            const SizedBox(height: 10),
            Text(_form.problem!,
                style: AppTypography.caption
                    .copyWith(fontSize: 12, color: AppColors.red)),
          ],
          const SizedBox(height: 22),
          QField(
            icon: Icons.monitor_weight_outlined,
            hint: AppLocalizations.of(context).weightKgLabel,
            keyboard: TextInputType.number,
            controller: _form.weight,
            trailing: Text(AppLocalizations.of(context).egWeight,
                style: const TextStyle(fontSize: 12, color: AppColors.textDim)),
          ),
          const SizedBox(height: 12),
          QField(
            icon: Icons.straighten,
            hint: AppLocalizations.of(context).heightCmLabel,
            keyboard: TextInputType.number,
            controller: _form.height,
            trailing: Text(AppLocalizations.of(context).egHeight,
                style: const TextStyle(fontSize: 12, color: AppColors.textDim)),
          ),
          const SizedBox(height: 12),
          QField(
            icon: Icons.cake_outlined,
            hint: AppLocalizations.of(context).ageLabel,
            keyboard: TextInputType.number,
            controller: _form.ageField,
            trailing: Text(AppLocalizations.of(context).egAge,
                style: const TextStyle(fontSize: 12, color: AppColors.textDim)),
          ),
        ],
      ),
    );
  }
}
