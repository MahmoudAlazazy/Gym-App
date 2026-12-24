import '../../../l10n/generated/app_localizations.dart';
import '../domain/entities/meal_entry.dart';

/// The word for a meal slot in the page's own language.
///
/// It was a private switch on the check-in screen. The screen picks the slot and
/// the label in the same place, so the two cannot drift apart.
String mealSlotName(AppLocalizations t, MealSlot slot) {
    switch (slot) {
      case MealSlot.breakfast:
        return t.slotBreakfast;
      case MealSlot.lunch:
        return t.slotLunch;
      case MealSlot.dinner:
        return t.slotDinner;
      case MealSlot.snack:
        return t.slotSnack;
    }
  }
