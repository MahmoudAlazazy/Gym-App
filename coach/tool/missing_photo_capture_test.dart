// The three places a meal picture has no fallback, captured.
//
//   flutter test --no-pub tool/missing_photo_capture_test.dart --update-goldens
//
// Each screen is given a meal whose picture address does not answer, which is
// what a coach sees when a photo was deleted from storage or the link expired.
// Nothing here is a mock of the app: the screens, their tiles and their sizes
// are the ones that ship. What is faked is only the data behind them, so the
// failure can be produced on demand.
import 'dart:io';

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
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../test/support/material_icon_font.dart';

/// `before` on the code as it was, `after` once each tile has a fallback.
const String _label = String.fromEnvironment('MP_LABEL', defaultValue: 'before');

/// An address nothing answers: the picture fails, which is the case in hand.
const String _deadPhoto = 'https://fitclub-api-9nnt.onrender.com/media/not-there.jpg';

const CoachMeal _meal = CoachMeal(
  id: 'm-1',
  nameEn: 'Grilled chicken',
  nameAr: 'صدور فراخ مشوية',
  kcal: 165,
  proteinG: 31,
  carbsG: 0,
  fatG: 3.6,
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
  Future<String> uploadPhoto({required Uint8List bytes, required String extension}) async => '';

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
            note: 'فراخ ورز',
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

Future<void> _loadFonts() async {
  Future<void> load(String family, List<String> paths) async {
    final loader = FontLoader(family);
    for (final path in paths) {
      loader.addFont(Future.value(ByteData.view(File(path).readAsBytesSync().buffer)));
    }
    await loader.load();
  }

  await load('Inter', [
    'assets/fonts/Inter-400.ttf',
    'assets/fonts/Inter-500.ttf',
    'assets/fonts/Inter-600.ttf',
    'assets/fonts/Inter-700.ttf',
  ]);
  await load('Cairo', [
    'assets/fonts/Cairo-400.ttf',
    'assets/fonts/Cairo-600.ttf',
    'assets/fonts/Cairo-700.ttf',
  ]);
  await load('BarlowCondensed', [
    'assets/fonts/BarlowCondensed-700.ttf',
    'assets/fonts/BarlowCondensed-800.ttf',
    'assets/fonts/BarlowCondensed-700-italic.ttf',
    'assets/fonts/BarlowCondensed-800-italic.ttf',
  ]);
  final iconFile = materialIconFont();
  if (iconFile != null) {
    final bytes = await iconFile.readAsBytes();
    final loader = FontLoader('MaterialIcons')
      ..addFont(Future.value(ByteData.view(bytes.buffer)));
    await loader.load();
  }
}

Future<void> _shoot(WidgetTester tester, String name, Widget screen,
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
    home: screen,
  ));
  // The image load has to fail before the picture is taken; the binding answers
  // it with an error, which is the state being captured.
  await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 600)));
  await tester.pumpAndSettle();
  await expectLater(find.byType(MaterialApp),
      matchesGoldenFile(
          '../../docs/visual-baseline-coach/missing-photo/$_label-$name.png'));
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(minutes: 2));
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await _loadFonts();
  });

  testWidgets('a meal in the library whose picture does not answer', (tester) async {
    final cubit = MealsCubit(_Meals());
    await cubit.load();
    await _shoot(tester, 'meal-library', MealLibraryScreen(controller: cubit));
    await cubit.close();
  });

  testWidgets('the meal editor, photo card', (tester) async {
    await _shoot(tester, 'meal-editor', MealEditorScreen(repository: _Meals(), meal: _meal));
  });

  testWidgets('a client meal check-in whose picture does not answer', (tester) async {
    final detail = ClientDetailCubit(_Clients(), 'c-1');
    await detail.load();
    await _shoot(tester, 'client-detail', ClientDetailScreen(clientId: 'c-1', controller: detail),
        size: const Size(672, 2200));
    await detail.close();
  });
}
