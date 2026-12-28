import 'package:fit_club_coach/core/ui/theme/app_theme.dart';
import 'package:fit_club_coach/features/clients/data/clients_repository.dart';
import 'package:fit_club_coach/features/clients/domain/client_detail.dart';
import 'package:fit_club_coach/features/clients/domain/coach_client.dart';
import 'package:fit_club_coach/features/clients/presentation/clients_cubit.dart';
import 'package:fit_club_coach/features/clients/presentation/screens/client_detail_screen.dart';
import 'package:fit_club_coach/features/meals/data/meals_repository.dart';
import 'package:fit_club_coach/features/meals/domain/coach_meal.dart';
import 'package:fit_club_coach/features/meals/presentation/meals_cubit.dart';
import 'package:fit_club_coach/features/meals/presentation/screens/meal_editor_screen.dart';
import 'package:fit_club_coach/features/meals/presentation/screens/meal_library_screen.dart';
import 'package:fit_club_coach/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_image_cache.dart';

/// A meal picture that does not answer leaves the app's own mark.
///
/// All three tiles used to hand the failure to Flutter, which draws a red X -
/// and the editor printed the framework's English line, URL and all, across the
/// card. Each tile now falls back to the same thing it shows when there is no
/// picture at all. Drawn at a real phone's width, so an overflow fails the test.
const String _deadPhoto = 'https://fitclub-api-9nnt.onrender.com/media/not-there.jpg';

const CoachMeal _meal = CoachMeal(
  id: 'm-1',
  nameEn: 'Grilled chicken',
  nameAr: 'صدور فراخ مشوية',
  kcal: 165,
  proteinG: 31,
  photoPath: 'not-there.jpg',
);

class _Meals implements MealsRepository {
  @override
  Future<List<CoachMeal>> loadMeals({String query = ''}) async => const [_meal];

  @override
  Future<List<CatalogueFood>> searchCatalogue(String query) async => const [];

  @override
  Future<String> saveMeal(CoachMealDraft draft) async => 'm-1';

  @override
  Future<void> deleteMeal(String id) async {}

  @override
  Future<String> uploadPhoto({required List<int> bytes, required String extension}) async => '';

  @override
  Future<String?> photoUrl(String path) async => _deadPhoto;
}

class _Clients implements ClientsRepository {
  @override
  Future<List<CoachClient>> loadClients() async => const [
        CoachClient(id: 'c-1', fullName: 'أحمد سيد'),
      ];

  @override
  Future<ClientDetail> loadDetail(String clientId) async => ClientDetail(
        client: const CoachClient(id: 'c-1', fullName: 'أحمد سيد'),
        recentMeals: [
          MealCheckIn(
            id: 'mc-1',
            mealType: 'lunch',
            takenAt: DateTime(2026, 12, 20, 13, 20),
            calories: 620,
            photoUrl: _deadPhoto,
          ),
        ],
      );

  @override
  Future<void> approveTargets(String clientId, dynamic numbers) async {}

  @override
  Future<void> removeMealPhoto(String clientId, String mealId) async {}
}

Future<void> _pump(WidgetTester tester, Widget screen,
    {Size size = const Size(672, 1456)}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 2.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: AppTheme.dark,
    locale: const Locale('ar'),
    supportedLocales: const [Locale('en'), Locale('ar')],
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    home: withFakeImageCache(screen, failing: true),
  ));
  // Let the load fail, which is the state under test.
  await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 400)));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('a meal in the library falls back to its own mark', (tester) async {
    final cubit = MealsCubit(_Meals());
    await cubit.load();
    await _pump(tester, MealLibraryScreen(controller: cubit));

    expect(find.byIcon(Icons.restaurant_outlined), findsWidgets);
    expect(find.textContaining('HTTP request failed'), findsNothing);
    await cubit.close();
  });

  testWidgets('the meal editor falls back to the card that asks for a photo',
      (tester) async {
    await _pump(tester, MealEditorScreen(repository: _Meals(), meal: _meal));

    // The rebuilt card asks for a photo with its own camera mark.
    expect(find.byIcon(Icons.photo_camera_rounded), findsWidgets);
    // The framework's own line named the address and the status code in English.
    expect(find.textContaining('HTTP request failed'), findsNothing);
    expect(find.textContaining('fitclub-api'), findsNothing);
  });

  testWidgets('a client check-in falls back to its own mark', (tester) async {
    final detail = ClientDetailCubit(_Clients(), 'c-1');
    await detail.load();
    await _pump(tester, ClientDetailScreen(clientId: 'c-1', controller: detail),
        size: const Size(672, 2200));

    // The row now falls back to the dish picture the reference shows, so what
    // matters is that the section drew and no framework error came through.
    expect(find.byIcon(Icons.restaurant_rounded), findsWidgets);
    expect(find.textContaining('HTTP request failed'), findsNothing);
    await detail.close();
  });
}
