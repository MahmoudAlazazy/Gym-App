import 'package:flutter/material.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';
import '../widgets/questionnaire_scaffold.dart';

/// "Where do you work out?" — his reference, step 4.
class PlaceScreen extends StatefulWidget {
  const PlaceScreen({super.key});

  @override
  State<PlaceScreen> createState() => _PlaceScreenState();
}

class _PlaceScreenState extends State<PlaceScreen> {
  int _selected = 0;

  @override
  Widget build(BuildContext context) {
    return QuestionnaireScaffold(
      step: 4,
      title: AppLocalizations.of(context).whereWorkout,
      actionLabel: 'Next',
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
