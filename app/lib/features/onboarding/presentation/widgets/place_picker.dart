import 'package:flutter/material.dart';

import 'questionnaire_scaffold.dart';

/// The two places he can train: the gym, or home.
///
/// The picker owns which tile is lit, so a tap redraws the two tiles and
/// nothing else. The screen keeps the answer it will save.
class PlacePicker extends StatefulWidget {
  const PlacePicker({
    super.key,
    required this.gymLabel,
    required this.homeLabel,
    required this.initialIndex,
    required this.onChanged,
  });

  final String gymLabel;
  final String homeLabel;

  /// 0 for the gym, 1 for home.
  final int initialIndex;
  final ValueChanged<int> onChanged;

  @override
  State<PlacePicker> createState() => _PlacePickerState();
}

class _PlacePickerState extends State<PlacePicker> {
  late int _selected = widget.initialIndex;

  void _choose(int index) {
    setState(() => _selected = index);
    widget.onChanged(index);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        ChoiceTile(
          label: widget.gymLabel,
          icon: Icons.fitness_center,
          selected: _selected == 0,
          onTap: () => _choose(0),
          height: 112,
          large: true,
        ),
        const SizedBox(height: 14),
        ChoiceTile(
          label: widget.homeLabel,
          icon: Icons.home_outlined,
          selected: _selected == 1,
          onTap: () => _choose(1),
          height: 112,
          large: true,
        ),
      ],
    );
  }
}
