import 'dart:typed_data';

import 'meal_entry.dart';

/// What the client composed on the check-in screen, as one value.
///
/// It carries the photo as well as the slot, the note and the calories, so the
/// save path receives everything the screen collected and nothing is dropped on
/// the way: the photo used to be shown and then thrown away.
class MealCheckInDraft {
  const MealCheckInDraft({
    required this.slot,
    required this.note,
    this.calories,
    this.photoBytes,
    this.libraryMealId,
    this.mealName,
  });

  final MealSlot slot;
  final String note;

  /// What the client typed, or what the coach's library meal carries.
  final int? calories;
  final Uint8List? photoBytes;

  /// Set when the client picked a meal from his coach's library.
  final String? libraryMealId;

  /// The picked meal's name, which is also what the note starts from.
  final String? mealName;
}
