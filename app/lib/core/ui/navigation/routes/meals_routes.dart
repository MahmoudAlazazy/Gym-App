// The meals routes.

import '../nav_support.dart';
import '../../../../features/meals/domain/entities/meal_entry.dart';
import '../../../../features/meals/presentation/screens/food_search_screen.dart';
import '../../../../features/nutrition/presentation/nutrition_plan_screen.dart';
import '../route_paths.dart';

Map<String, WidgetBuilder> get mealsRoutes => {
      // No coach, or no plan sent yet: the add button searches the food catalogue.
      mealSearch: (context) {
        final slot = ModalRoute.of(context)?.settings.arguments;
        final entry = ServiceLocator.logMealEntry;
        return FoodSearchScreen(
          initialSlot: slot is MealSlot ? slot : MealSlot.lunch,
          search: ServiceLocator.foodSearch?.call,
          onLog: entry == null
              ? null
              : (food, grams, slot) {
                  final factor = grams / 100;
                  return entry(MealEntry(
                    id: '',
                    eatenOn: DateTime.now(),
                    slot: slot,
                    name: food.label(arabic: false),
                    amount: grams,
                    unit: 'g',
                    grams: grams,
                    energyKcal: food.kcalPer100 * factor,
                    proteinG: food.proteinPer100 * factor,
                    carbG: food.carbsPer100 * factor,
                    fatG: food.fatPer100 * factor,
                    foodId: food.id,
                    note: food.label(arabic: true) == food.label(arabic: false)
                        ? null
                        : food.label(arabic: true),
                  )).then((_) {});
                },
        );
      },
      mealLog: (context) => MealLogHost(
            load: ServiceLocator.loadMealDay,
            loadPlan: ServiceLocator.nutritionRepository?.plan,
            onOpenPlan: () {
              final repository = ServiceLocator.nutritionRepository;
              if (repository == null) return;
              Navigator.of(context).push(MaterialPageRoute<void>(
                builder: (_) => NutritionPlanScreen(repository: repository),
              ));
            },
            onAddEntry: (slot) => Navigator.of(context).pushNamed(
              mealSearch,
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
