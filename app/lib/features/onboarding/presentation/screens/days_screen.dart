import 'package:flutter/material.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';
import '../../domain/entities/goal_profile.dart';
import '../goal_profile_controller.dart';
import '../widgets/questionnaire_scaffold.dart';

/// "How many days per week can you work out?" — his reference, step 3.
class DaysScreen extends StatefulWidget {
  const DaysScreen({super.key, this.controller, this.onNext});

  final GoalProfileController? controller;
  final VoidCallback? onNext;

  @override
  State<DaysScreen> createState() => _DaysScreenState();
}

class _DaysScreenState extends State<DaysScreen> {
  int _selected = 1;

  /// The answer each tile stands for, so the number saved is the number shown.
  static const _values = [2, 4, 6, 7];

  @override
  void initState() {
    super.initState();
    final days = widget.controller?.answers.daysPerWeek;
    if (days != null) {
      final index = _values.indexOf(days);
      if (index >= 0) _selected = index;
    }
  }

  Future<void> _next() async {
    final controller = widget.controller;
    if (controller != null) {
      final ok = await controller
          .saveStep(GoalAnswers(daysPerWeek: _values[_selected]));
      if (!mounted) return;
      if (!ok) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context).saveFailed)),
        );
        return;
      }
    }
    widget.onNext?.call();
  }

  @override
  Widget build(BuildContext context) {
    return QuestionnaireScaffold(
      step: 3,
      title: AppLocalizations.of(context).daysQuestion,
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
                      label: [
                        AppLocalizations.of(context).days12,
                        AppLocalizations.of(context).days34,
                        AppLocalizations.of(context).days56,
                        AppLocalizations.of(context).days7,
                      ][row * 2 + col],
                      icon: Icons.event_available_outlined,
                      selected: _selected == row * 2 + col,
                      onTap: () => setState(() => _selected = row * 2 + col),
                      height: 104,
                    ),
                  ),
                  if (col == 0) const SizedBox(width: 12),
                ],
              ],
            ),
            if (row == 0) const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }
}
