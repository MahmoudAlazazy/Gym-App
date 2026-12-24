import 'package:flutter/material.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';
import '../../domain/entities/goal_profile.dart';
import '../goal_profile_cubit.dart';
import '../widgets/questionnaire_scaffold.dart';

/// "Where do you work out?" — his reference, step 4.
class PlaceScreen extends StatefulWidget {
  const PlaceScreen({super.key, this.controller, this.onNext});

  final GoalProfileCubit? controller;
  final VoidCallback? onNext;

  @override
  State<PlaceScreen> createState() => _PlaceScreenState();
}

class _PlaceScreenState extends State<PlaceScreen> {
  int _selected = 0;

  @override
  void initState() {
    super.initState();
    if (widget.controller?.state.answers.environment ==
        TrainingEnvironment.home) {
      _selected = 1;
    }
  }

  Future<void> _next() async {
    final controller = widget.controller;
    if (controller != null) {
      final ok = await controller.saveStep(GoalAnswers(
        environment:
            _selected == 0 ? TrainingEnvironment.gym : TrainingEnvironment.home,
      ));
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
      step: 4,
      title: AppLocalizations.of(context).whereWorkout,
      actionLabel: AppLocalizations.of(context).nextWord,
      onAction: _next,
      child: Column(
        children: [
          ChoiceTile(
            label: AppLocalizations.of(context).atGym,
            icon: Icons.fitness_center,
            selected: _selected == 0,
            onTap: () => setState(() => _selected = 0),
            height: 112,
            large: true,
          ),
          const SizedBox(height: 14),
          ChoiceTile(
            label: AppLocalizations.of(context).atHome,
            icon: Icons.home_outlined,
            selected: _selected == 1,
            onTap: () => setState(() => _selected = 1),
            height: 112,
            large: true,
          ),
        ],
      ),
    );
  }
}
