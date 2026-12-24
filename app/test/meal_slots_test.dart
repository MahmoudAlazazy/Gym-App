import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/features/meals/domain/entities/meal_entry.dart';
import 'package:gym_app/features/meals/presentation/meal_slots.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

void main() {
  late AppLocalizations en;
  setUpAll(() async {
    en = await AppLocalizations.delegate.load(const Locale('en'));
  });

  test('every slot has its own word', () {
    final words = MealSlot.values.map((s) => mealSlotName(en, s)).toList();
    expect(words.toSet().length, MealSlot.values.length);
    expect(words, isNot(contains('')));
  });

  test('breakfast is the breakfast word', () {
    expect(mealSlotName(en, MealSlot.breakfast), en.slotBreakfast);
  });
}
