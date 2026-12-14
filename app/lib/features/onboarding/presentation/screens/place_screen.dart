import 'package:flutter/material.dart';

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
      title: 'Where do you work out?',
      actionLabel: 'Next',
      child: Column(
        children: [
          ChoiceTile(
            label: 'At the Gym',
            icon: Icons.fitness_center,
            selected: _selected == 0,
            onTap: () => setState(() => _selected = 0),
            height: 112,
            large: true,
          ),
          const SizedBox(height: 14),
          ChoiceTile(
            label: 'At Home',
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
