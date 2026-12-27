import 'package:flutter/material.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../domain/entities/food_hit.dart';
import '../../domain/entities/meal_entry.dart';

class GramsSheet extends StatefulWidget {
  const GramsSheet({
    required this.food,
    required this.initialSlot,
    required this.slot,
    required this.onSlot,
  });

  final FoodHit food;
  final MealSlot initialSlot;
  final MealSlot slot;
  final void Function(MealSlot slot) onSlot;

  @override
  State<GramsSheet> createState() => _GramsSheetState();
}

class _GramsSheetState extends State<GramsSheet> {
  String _slotName(AppLocalizations t, MealSlot slot) => switch (slot) {
        MealSlot.breakfast => t.slotBreakfast,
        MealSlot.lunch => t.slotLunch,
        MealSlot.dinner => t.slotDinner,
        MealSlot.snack => t.slotSnack,
      };

  final TextEditingController _grams = TextEditingController(text: '100');
  late MealSlot _slot = widget.slot;

  @override
  void dispose() {
    _grams.dispose();
    super.dispose();
  }

  double get _amount {
    final value = double.tryParse(_grams.text.trim().replaceAll(',', '.'));
    return value == null || value <= 0 ? 0 : value;
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final f = widget.food;
    final factor = _amount / 100;
    final kcal = f.kcalPer100 * factor;
    return Padding(
      padding: EdgeInsets.fromLTRB(
          16, 18, 16, 16 + MediaQuery.of(context).viewInsets.bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
              f.label(
                  arabic: Localizations.localeOf(context).languageCode == 'ar'),
              style: AppTypography.title.copyWith(fontSize: 16)),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _grams,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  onChanged: (_) => setState(() {}),
                  style: AppTypography.subtitle.copyWith(fontSize: 15),
                  decoration: InputDecoration(labelText: t.foodGrams),
                ),
              ),
              const SizedBox(width: 12),
              Text(t.kcalValue('${kcal.round()}'),
                  style: AppTypography.title
                      .copyWith(fontSize: 16, color: AppColors.red)),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            children: [
              for (final slot in MealSlot.values)
                ChoiceChip(
                  selected: _slot == slot,
                  label: Text(_slotName(t, slot),
                      style: AppTypography.caption.copyWith(fontSize: 12)),
                  onSelected: (_) => setState(() => _slot = slot),
                ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _amount <= 0
                  ? null
                  : () => Navigator.of(context).pop(_amount),
              child: Text(t.foodAddToDay,
                  style: AppTypography.label.copyWith(fontSize: 14)),
            ),
          ),
        ],
      ),
    );
  }
}
