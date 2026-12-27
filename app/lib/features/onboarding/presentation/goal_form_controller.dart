import 'package:flutter/material.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

import '../domain/entities/goal_profile.dart';
import 'goal_profile_cubit.dart';

/// The goal step's answers: which tile is picked, the three numbers he typed,
/// and the line that says which one is wrong.
///
/// It was six setState calls on the screen. The screen listens now.
class GoalFormController extends ChangeNotifier {
  GoalFormController({
    required this.cubit,
    FitnessGoal? goal,
    double? weightKg,
    double? heightCm,
    int? age,
  }) {
    final index = goal == null ? -1 : goalValues.indexOf(goal);
    if (index >= 0) selected = index;
    if (weightKg != null) weight.text = _trim(weightKg);
    if (heightCm != null) height.text = _trim(heightCm);
    if (age != null) ageField.text = '$age';
  }

  final GoalProfileCubit? cubit;

  /// The four goals in the order the tiles are drawn.
  static const goalValues = <FitnessGoal>[
    FitnessGoal.loseWeight,
    FitnessGoal.buildMuscle,
    FitnessGoal.getInShape,
    FitnessGoal.generalFitness,
  ];

  int selected = 0;

  final TextEditingController weight = TextEditingController();
  final TextEditingController height = TextEditingController();
  final TextEditingController ageField = TextEditingController();

  /// The line under the fields, when one of them is wrong or the save failed.
  String? problem;

  bool _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    weight.dispose();
    height.dispose();
    ageField.dispose();
    super.dispose();
  }

  void _change(void Function() change) {
    change();
    if (!_disposed) notifyListeners();
  }

  void choose(int index) => _change(() => selected = index);

  static String _trim(double v) =>
      v == v.roundToDouble() ? '${v.toInt()}' : '$v';

  /// Checks the three numbers and saves the step. True means the flow moves on.
  Future<bool> submit(AppLocalizations t) async {
    final typedWeight = double.tryParse(weight.text.replaceAll(',', '.'));
    final typedHeight = double.tryParse(height.text.replaceAll(',', '.'));
    final typedAge = int.tryParse(ageField.text);
    if (typedWeight == null || typedWeight < 25 || typedWeight > 300) {
      _change(() => problem = t.enterWeight);
      return false;
    }
    if (typedHeight == null || typedHeight < 100 || typedHeight > 250) {
      _change(() => problem = t.enterHeight);
      return false;
    }
    if (typedAge == null || typedAge < 12 || typedAge > 100) {
      _change(() => problem = t.enterAge);
      return false;
    }
    _change(() => problem = null);

    final step = GoalAnswers(
      goal: goalValues[selected],
      weightKg: typedWeight,
      heightCm: typedHeight,
      age: typedAge,
    );
    final controller = cubit;
    if (controller == null) return true;
    final ok = await controller.saveStep(step);
    if (_disposed) return ok;
    if (!ok) {
      _change(() => problem = t.saveFailed);
      return false;
    }
    return true;
  }
}
