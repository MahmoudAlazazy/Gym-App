import 'package:fit_club_coach/core/ui/theme/app_theme.dart';
import 'package:fit_club_coach/features/meals/data/meals_repository.dart';
import 'package:fit_club_coach/features/meals/di/meals_module.dart';
import 'package:fit_club_coach/features/meals/domain/coach_meal.dart';
import 'package:fit_club_coach/features/meals/presentation/meals_cubit.dart';
import 'package:fit_club_coach/features/meals/presentation/screens/meal_editor_screen.dart';
import 'package:fit_club_coach/features/meals/presentation/screens/meal_library_screen.dart';
import 'package:fit_club_coach/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const CoachMeal _meal = CoachMeal(
  id: 'm-1',
  nameEn: 'Grilled chicken',
  nameAr: 'صدور فراخ مشوية',
  kcal: 165,
  proteinG: 31,
  carbsG: 0,
  fatG: 3.6,
);

class _Meals implements MealsRepository {
  @override
  Future<List<CoachMeal>> loadMeals({String query = ''}) async =>
      query.trim().isEmpty ? const [_meal] : const [];

  @override
  Future<List<CatalogueFood>> searchCatalogue(String query) async => const [];

  @override
  Future<String> saveMeal(CoachMealDraft draft) async => 'm-1';

  @override
  Future<void> deleteMeal(String id) async {}

  @override
  Future<String> uploadPhoto(
          {required List<int> bytes, required String extension}) async =>
      '';

  @override
  Future<String?> photoUrl(String path) async => null;
}

Future<void> _pump(WidgetTester tester, Widget screen) async {
  tester.view.physicalSize = const Size(672, 1456);
  tester.view.devicePixelRatio = 2.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: AppTheme.dark,
    locale: const Locale('en'),
    supportedLocales: const [Locale('en'), Locale('ar')],
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    home: screen,
  ));
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() => mealsContainer.registerSingleton<MealsRepository>(_Meals()));

  testWidgets('a meal row opens that meal in the editor', (tester) async {
    final cubit = MealsCubit(_Meals());
    await cubit.load();
    await _pump(tester, MealLibraryScreen(controller: cubit));

    expect(find.byType(MealEditorScreen), findsNothing);
    await tester.tap(find.text('Grilled chicken'));
    await tester.pumpAndSettle();

    expect(find.byType(MealEditorScreen), findsOneWidget);
    // The editor carries that meal's own numbers, not a blank form.
    expect(find.text('165'), findsWidgets);
    await cubit.close();
  });

  testWidgets('a search with no matches says so instead of an empty library',
      (tester) async {
    final cubit = MealsCubit(_Meals());
    await cubit.load();
    cubit.search('zzz');
    await cubit.load();
    await _pump(tester, MealLibraryScreen(controller: cubit));

    expect(find.text('Nothing matches that.'), findsOneWidget);
    // The library is not empty, so it is not the moment to offer a new meal.
    expect(find.text('New Meal'), findsNothing);
    await cubit.close();
  });
}
