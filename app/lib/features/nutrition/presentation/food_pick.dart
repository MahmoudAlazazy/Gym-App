import 'package:flutter/material.dart';

import '../../../core/di/service_locator.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../meals/domain/entities/meal_entry.dart';
import '../../meals/presentation/screens/food_search_screen.dart';

/// What he chose to put in his plan instead: a catalogue food and a weight.
typedef FoodPick = ({String foodId, double grams});

/// The food catalogue, then a weight. One door for both swaps: an item and a
/// whole meal ask the same question.
Future<FoodPick?> pickFoodReplacement(BuildContext context) async {
  final search = ServiceLocator.foodSearch;
  final l = AppLocalizations.of(context);
  if (search == null) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(l.foodSearchFailed)));
    return null;
  }
  final pick = await Navigator.of(context).push<FoodPick>(
    MaterialPageRoute<FoodPick>(
      builder: (inner) => FoodSearchScreen(
        search: search.call,
        initialSlot: MealSlot.lunch,
        onLog: (food, grams, _) async {
          Navigator.of(inner).pop<FoodPick>((foodId: food.id, grams: grams));
        },
      ),
    ),
  );
  return pick;
}
