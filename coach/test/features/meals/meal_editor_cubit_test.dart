import 'dart:typed_data';

import 'package:fit_club_coach/features/meals/data/meals_repository.dart';
import 'package:fit_club_coach/features/meals/domain/coach_meal.dart';
import 'package:fit_club_coach/features/meals/presentation/meal_editor_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

class _Repository implements MealsRepository {
  _Repository({this.failsOnSave = false});

  bool failsOnSave;
  CoachMealDraft? saved;
  String uploadedExtension = '';
  int uploads = 0;

  @override
  Future<List<CoachMeal>> loadMeals({String query = ''}) async => const [];

  @override
  Future<List<CatalogueFood>> searchCatalogue(String query) async => const [];

  @override
  Future<String> saveMeal(CoachMealDraft draft) async {
    if (failsOnSave) throw StateError('the server said no');
    saved = draft;
    return 'meal-1';
  }

  @override
  Future<void> deleteMeal(String id) async {}

  @override
  Future<String> uploadPhoto({required Uint8List bytes, required String extension}) async {
    uploads++;
    uploadedExtension = extension;
    return '/api/v1/uploads/meal.$extension';
  }

  @override
  Future<String?> photoUrl(String path) async => 'https://cdn.example/$path';
}

CoachMeal _meal() => const CoachMeal(
      id: 'meal-1',
      nameEn: 'Oats',
      nameAr: 'شوفان',
      kcal: 380,
      proteinG: 12,
      carbsG: 60,
      fatG: 7,
      photoPath: '/api/v1/uploads/oats.jpg',
    );

void main() {
  test('a new meal opens empty', () async {
    final cubit = MealEditorCubit();
    expect(cubit.state.nameEn, '');
    expect(cubit.state.kcal, '');
    expect(cubit.state.id, isNull);
    await cubit.close();
  });

  test('an existing meal fills the draft back in', () async {
    final cubit = MealEditorCubit(meal: _meal());
    expect(cubit.state.nameAr, 'شوفان');
    expect(cubit.state.nameEn, 'Oats');
    expect(cubit.state.kcal, '380');
    expect(cubit.state.photoPath, '/api/v1/uploads/oats.jpg');
    expect(cubit.state.id, 'meal-1');
    await cubit.close();
  });

  test('a barcode fills the numbers and the name in its own language', () async {
    final cubit = MealEditorCubit();
    final message = await cubit.lookUpBarcode(
      ' 6221031 ',
      lookup: (code) async => const BarcodeProduct(
        barcode: '6221031',
        name: 'زبادي',
        kcalPer100g: 63,
        proteinPer100g: 5,
      ),
      notFoundMessage: 'not found',
      failedMessage: 'failed',
    );
    expect(message, isNull);
    expect(cubit.state.barcode, '6221031');
    expect(cubit.state.nameAr, 'زبادي');
    expect(cubit.state.nameEn, 'زبادي');
    expect(cubit.state.kcal, '63');
    expect(cubit.state.carbs, '');
    expect(cubit.state.lookingUp, isFalse);
    await cubit.close();
  });

  test('a product the catalogue does not have says so', () async {
    final cubit = MealEditorCubit();
    final message = await cubit.lookUpBarcode(
      '000',
      lookup: (code) async => null,
      notFoundMessage: 'not found',
      failedMessage: 'failed',
    );
    expect(message, 'not found');
    expect(cubit.state.lookingUp, isFalse);
    await cubit.close();
  });

  test('a lookup that could not be made says that instead', () async {
    final cubit = MealEditorCubit();
    final message = await cubit.lookUpBarcode(
      '111',
      lookup: (code) async => throw StateError('offline'),
      notFoundMessage: 'not found',
      failedMessage: 'failed',
    );
    expect(message, 'failed');
    expect(cubit.state.lookingUp, isFalse);
    await cubit.close();
  });

  test('an empty barcode asks nothing', () async {
    final cubit = MealEditorCubit();
    var asked = false;
    await cubit.lookUpBarcode(
      '   ',
      lookup: (code) async {
        asked = true;
        return null;
      },
      notFoundMessage: 'not found',
      failedMessage: 'failed',
    );
    expect(asked, isFalse);
    await cubit.close();
  });

  test('a catalogue row fills the fields and remembers where it came from', () async {
    final cubit = MealEditorCubit();
    cubit.applyCatalogue(const CatalogueFood(
      fdcId: 42,
      nameEn: 'Lentils',
      nameAr: 'عدس',
      kcal: 116,
      proteinG: 9,
      carbsG: 20,
      fatG: 0.4,
    ));
    expect(cubit.state.nameEn, 'Lentils');
    expect(cubit.state.nameAr, 'عدس');
    expect(cubit.state.kcal, '116');
    expect(cubit.state.sourceFdcId, 42);
    await cubit.close();
  });

  test('a meal with no name is refused before anything is written', () async {
    final repository = _Repository();
    final cubit = MealEditorCubit();
    final outcome = await cubit.save(repository);
    expect(outcome, MealSaveOutcome.needsName);
    expect(repository.saved, isNull);
    await cubit.close();
  });

  test('a picked photo is uploaded and its path saved with the meal', () async {
    final repository = _Repository();
    final cubit = MealEditorCubit();
    cubit
      ..applyCatalogue(const CatalogueFood(fdcId: 1, nameEn: 'Rice', kcal: 130))
      ..pickPhoto(Uint8List.fromList(const [1, 2, 3]), 'png');
    final outcome = await cubit.save(repository);
    expect(outcome, MealSaveOutcome.saved);
    expect(repository.uploads, 1);
    expect(repository.uploadedExtension, 'png');
    expect(repository.saved?.photoPath, '/api/v1/uploads/meal.png');
    expect(cubit.state.saving, isFalse);
    await cubit.close();
  });

  test('a save the server turned down reports a failure and clears the wait', () async {
    final repository = _Repository(failsOnSave: true);
    final cubit = MealEditorCubit();
    cubit.applyCatalogue(const CatalogueFood(fdcId: 1, nameEn: 'Rice', kcal: 130));
    final outcome = await cubit.save(repository);
    expect(outcome, MealSaveOutcome.failed);
    expect(cubit.state.saving, isFalse);
    await cubit.close();
  });

  test('the catalogue sheet holds its rows, its wait and its failure', () async {
    final cubit = CatalogueSearchCubit(search: (query) async => const [
          CatalogueFood(fdcId: 7, nameEn: 'Bread', kcal: 250),
        ]);
    expect(cubit.state.loading, isTrue);
    await cubit.run('bread');
    expect(cubit.state.foods.single.nameEn, 'Bread');
    expect(cubit.state.loading, isFalse);
    expect(cubit.state.failure, isNull);
    await cubit.close();
  });

  test('a catalogue search that failed keeps the error for the retry', () async {
    final cubit = CatalogueSearchCubit(search: (query) async => throw StateError('down'));
    await cubit.run('');
    expect(cubit.state.failure, isA<StateError>());
    expect(cubit.state.loading, isFalse);
    await cubit.close();
  });
}
