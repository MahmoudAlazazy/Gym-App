import 'package:flutter/material.dart';

import 'goal_profile_controller.dart';
import 'screens/days_screen.dart';
import 'screens/goal_screen.dart';
import 'screens/injuries_screen.dart';
import 'screens/place_screen.dart';

/// The four steps as one flow, each saving through the same controller.
///
/// One controller for the whole flow on purpose: step 2 sends the goal, step 3
/// adds the days, step 4 the place, step 5 marks it complete - and every save
/// carries what came before, because [GoalProfileController] merges. A client who
/// closes the app halfway keeps what he answered; a coach reads the newest row.
class QuestionnaireFlow extends StatefulWidget {
  const QuestionnaireFlow({super.key, this.controller, this.onDone});

  final GoalProfileController? controller;

  /// Called when the last step is saved. The flow does not know where the app
  /// goes next; the route does.
  final VoidCallback? onDone;

  @override
  State<QuestionnaireFlow> createState() => _QuestionnaireFlowState();
}

class _QuestionnaireFlowState extends State<QuestionnaireFlow> {
  int _step = 0;

  void _next() => setState(() => _step = (_step + 1).clamp(0, 3));

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    return switch (_step) {
      0 => GoalScreen(controller: controller, onNext: _next),
      1 => DaysScreen(controller: controller, onNext: _next),
      2 => PlaceScreen(controller: controller, onNext: _next),
      _ => InjuriesScreen(controller: controller, onFinish: widget.onDone),
    };
  }
}
