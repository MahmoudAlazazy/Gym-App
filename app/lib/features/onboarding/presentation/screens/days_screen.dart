import 'package:flutter/material.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';
import '../widgets/questionnaire_scaffold.dart';

/// "How many days per week can you work out?" — his reference, step 3.
class DaysScreen extends StatefulWidget {
  const DaysScreen({super.key});

  @override
  State<DaysScreen> createState() => _DaysScreenState();
}

class _DaysScreenState extends State<DaysScreen> {
  int _selected = 1;

  static const _options = ['1-2\nDays', '3-4\nDays', '5-6\nDays', '7\nDays'];

  @override
  Widget build(BuildContext context) {
    return QuestionnaireScaffold(
      step: 3,
      title: AppLocalizations.of(context).daysQuestion,
      actionLabel: 'Next',
      child: Column(
        children: [
          for (var row = 0; row < 2; row++) ...[
            Row(
              children: [
                for (var col = 0; col < 2; col++) ...[
                  Expanded(
                    child: ChoiceTile(
                      label: _options[row * 2 + col],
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
