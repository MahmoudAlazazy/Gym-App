


// The meals routes.


import '../nav_support.dart';
import '../route_paths.dart';

Map<String, WidgetBuilder> get mealsRoutes => {
  mealLog: (context) => MealLogHost(
        load: ServiceLocator.loadMealDay,
        onAddEntry: (slot) => Navigator.of(context).pushNamed(
          mealCheckIn,
          arguments: slot,
        ),
        onAddPhoto: (slot) => Navigator.of(context).pushNamed(
          mealCheckIn,
          arguments: slot,
        ),
      ),
  // The send writes through the same use case the rest of the app uses.
  // With no backend there is no use case, so onSend stays null and the
  // screen shows its demo badge instead of a button that pretends.
  mealCheckIn: (context) {
    final slot = ModalRoute.of(context)?.settings.arguments;
    final save = ServiceLocator.saveMealCheckIn;
    return MealCheckInScreen(
      initialSlot: slot is MealSlot ? slot : MealSlot.lunch,
      // The draft carries the photo and the calories with the slot and
      // the note, so nothing the screen collected is dropped on the way
      // to the row.
      onSend: save == null
          ? null
          : (draft) {
              unawaited(save(
                slot: draft.slot,
                calories: draft.calories ?? 0,
                note: draft.note.trim().isEmpty ? null : draft.note.trim(),
                photoBytes: draft.photoBytes,
                libraryMealId: draft.libraryMealId,
              ).then((_) {
                if (context.mounted) Navigator.of(context).maybePop();
              }));
            },
    );
  },
};
