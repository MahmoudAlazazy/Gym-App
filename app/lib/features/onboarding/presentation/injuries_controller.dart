import 'package:flutter/material.dart';

import '../domain/entities/goal_profile.dart';
import 'goal_profile_cubit.dart';

/// The two optional rows on the last questionnaire step and the flag that says
/// a save is in flight.
///
/// It was three setState calls on the screen. The screen listens now, and shows
/// its own snackbar when the save comes back refused.
class InjuriesController extends ChangeNotifier {
  InjuriesController({
    required this.cubit,
    String? injuries,
    String? preferredTime,
  }) {
    if (injuries != null) this.injuries.text = injuries;
    if (preferredTime != null) time.text = preferredTime;
  }

  final GoalProfileCubit? cubit;

  final TextEditingController injuries = TextEditingController();
  final TextEditingController time = TextEditingController();

  /// True while the answers are on their way.
  bool saving = false;

  bool _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    injuries.dispose();
    time.dispose();
    super.dispose();
  }

  void _change(void Function() change) {
    change();
    if (!_disposed) notifyListeners();
  }

  /// Saves the two answers as complete. Returns false only when the server
  /// refused them; with no cubit there is nothing to save and the step is done.
  Future<bool> finish() async {
    _change(() => saving = true);
    final controller = cubit;
    if (controller == null) {
      _change(() => saving = false);
      return true;
    }
    final typedInjuries = injuries.text.trim();
    final typedTime = time.text.trim();
    final ok = await controller.saveStep(GoalAnswers(
      injuries: typedInjuries.isEmpty ? null : typedInjuries,
      preferredTime: typedTime.isEmpty ? null : typedTime,
      complete: true,
    ));
    if (_disposed) return ok;
    _change(() => saving = false);
    return ok;
  }
}
