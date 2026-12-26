// The meals routes.

import 'dart:typed_data';

import 'package:go_router/go_router.dart';

import '../../../../features/chat/domain/entities/chat_attachment.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../nav_support.dart';
import '../../../../features/meals/domain/entities/meal_entry.dart';
import '../../../../features/meals/presentation/screens/food_search_screen.dart';
import '../../../../features/nutrition/presentation/food_pick.dart';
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
            // Each of these completes when the page it opens closes, so the
            // day screen can read itself again: a meal that was just written
            // has to be on the day it was written to.
            onOpenPlan: () async {
              final repository = ServiceLocator.nutritionRepository;
              if (repository == null) return;
              await Navigator.of(context).push(MaterialPageRoute<void>(
                builder: (_) => NutritionPlanScreen(
                  repository: repository,
                  pickReplacement: () => pickFoodReplacement(context),
                ),
              ));
            },
            onAddEntry: (slot) async {
              await context.push(mealSearch, extra: slot);
            },
            onAddPhoto: (slot) async {
              await context.push(mealCheckIn, extra: slot);
            },
            // Swapping one food of the coach's plan from the day screen: the
            // same catalogue and the same endpoint the plan screen uses.
            onSwapFood: (food) async {
              final repository = ServiceLocator.nutritionRepository;
              if (repository == null || food.id == null) return;
              final pick = await pickFoodReplacement(context);
              if (pick == null) return;
              await repository.swapItem(food.id!, pick.foodId, pick.grams);
            },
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
                  final l = AppLocalizations.of(context);
                  unawaited(save(
                    slot: draft.slot,
                    calories: draft.calories ?? 0,
                    // The name a meal gets when he wrote no note is the app's
                    // own words, so it comes from the app's own language.
                    defaultName: l.mealCheckIn,
                    note: draft.note.trim().isEmpty ? null : draft.note.trim(),
                    photoBytes: draft.photoBytes,
                    libraryMealId: draft.libraryMealId,
                  ).then((_) async {
                    // The row is the record; the chat is where his coach
                    // actually sees it, with the photo and the numbers in one
                    // ordered message.
                    final attach = ServiceLocator.sendChatAttachment;
                    final message = ServiceLocator.sendChatMessage;
                    final bytes = draft.photoBytes;
                    if (attach != null && bytes != null && bytes.isNotEmpty) {
                      await attach(ChatAttachment(
                        name: 'meal.jpg',
                        bytes: Uint8List.fromList(bytes),
                        mime: 'image/jpeg',
                        type: 'image',
                      ));
                    }
                    if (message != null) {
                      await message(l.mealCheckInChat(
                        switch (draft.slot) {
                          MealSlot.breakfast => l.slotBreakfast,
                          MealSlot.lunch => l.slotLunch,
                          MealSlot.dinner => l.slotDinner,
                          MealSlot.snack => l.slotSnack,
                        },
                        '${draft.calories ?? 0}',
                        draft.note.trim().isEmpty ? '-' : draft.note.trim(),
                      ));
                    }
                    if (context.mounted) Navigator.of(context).maybePop();
                  }));
                },
        );
      },
    };
