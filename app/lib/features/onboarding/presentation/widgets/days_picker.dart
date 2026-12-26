import 'package:flutter/material.dart';

import 'questionnaire_scaffold.dart';

/// The four day-count tiles, two by two.
///
/// The picker owns which tile is lit, so a tap redraws the tiles and nothing
/// else. The screen keeps the number it will save; it does not need a rebuild
/// to know it.
class DaysPicker extends StatefulWidget {
  const DaysPicker({
    super.key,
    required this.labels,
    required this.initialIndex,
    required this.onChanged,
  });

  /// One label per tile, in reading order.
  final List<String> labels;
  final int initialIndex;
  final ValueChanged<int> onChanged;

  @override
  State<DaysPicker> createState() => _DaysPickerState();
}

class _DaysPickerState extends State<DaysPicker> {
  late int _selected = widget.initialIndex;

  void _choose(int index) {
    setState(() => _selected = index);
    widget.onChanged(index);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var row = 0; row < 2; row++) ...[
          Row(
            children: [
              for (var col = 0; col < 2; col++) ...[
                Expanded(
                  child: ChoiceTile(
                    label: widget.labels[row * 2 + col],
                    icon: Icons.event_available_outlined,
                    selected: _selected == row * 2 + col,
                    onTap: () => _choose(row * 2 + col),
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
    );
  }
}
