import 'dart:typed_data';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/observability/app_log.dart';
import '../data/meals_repository.dart';
import '../domain/coach_meal.dart';
import '../domain/meal_form.dart';
import '../../nutrition/food_category.dart';

/// What saving the meal ended in, in the screen's words.
enum MealSaveOutcome { saved, needsName, needsCalories, failed }

/// The meal as it is being written: the seven fields, the photo, and the two
/// flags that hold the buttons still.
class MealEditorState {
  const MealEditorState({
    this.nameAr = '',
    this.nameEn = '',
    this.kcal = '',
    this.protein = '',
    this.carbs = '',
    this.fat = '',
    this.barcode = '',
    this.photoBytes,
    this.photoPath,
    this.pendingExtension = 'jpg',
    this.sourceFdcId,
    this.saving = false,
    this.lookingUp = false,
    this.existingPhotoUrl,
    this.id,
  });

  final String nameAr;
  final String nameEn;
  final String kcal;
  final String protein;
  final String carbs;
  final String fat;
  final String barcode;

  /// The photo he just picked, still on the phone, and its extension.
  final Uint8List? photoBytes;
  final String? pendingExtension;

  /// The photo already on the meal, as a path on the API.
  final String? photoPath;

  /// The catalogue row this meal came from, when it came from one.
  final int? sourceFdcId;

  final bool saving;
  final bool lookingUp;

  /// The stored photo, as a URL the card can draw.
  final String? existingPhotoUrl;

  /// The row being edited, or null for a new meal.
  final String? id;

  MealEditorState copyWith({
    String? nameAr,
    String? nameEn,
    String? kcal,
    String? protein,
    String? carbs,
    String? fat,
    String? barcode,
    Uint8List? photoBytes,
    String? pendingExtension,
    String? photoPath,
    int? sourceFdcId,
    bool? saving,
    bool? lookingUp,
    String? existingPhotoUrl,
    String? id,
  }) =>
      MealEditorState(
        nameAr: nameAr ?? this.nameAr,
        nameEn: nameEn ?? this.nameEn,
        kcal: kcal ?? this.kcal,
        protein: protein ?? this.protein,
        carbs: carbs ?? this.carbs,
        fat: fat ?? this.fat,
        barcode: barcode ?? this.barcode,
        photoBytes: photoBytes ?? this.photoBytes,
        pendingExtension: pendingExtension ?? this.pendingExtension,
        photoPath: photoPath ?? this.photoPath,
        sourceFdcId: sourceFdcId ?? this.sourceFdcId,
        saving: saving ?? this.saving,
        lookingUp: lookingUp ?? this.lookingUp,
        existingPhotoUrl: existingPhotoUrl ?? this.existingPhotoUrl,
        id: id ?? this.id,
      );
}

/// One meal being written: what it is called, what is in it, and the photo.
///
/// The text controllers stay with the widget and mirror this state; the picker
/// and the toasts stay there too. What is here is the draft, the lookups that
/// fill it, and the write.
class MealEditorCubit extends Cubit<MealEditorState> {
  MealEditorCubit({CoachMeal? meal}) : super(_from(meal));

  static MealEditorState _from(CoachMeal? meal) {
    if (meal == null) return const MealEditorState();
    return MealEditorState(
      nameAr: meal.nameAr ?? '',
      nameEn: meal.nameEn,
      kcal: writeMealNumber(meal.kcal),
      protein: writeMealNumber(meal.proteinG),
      carbs: writeMealNumber(meal.carbsG),
      fat: writeMealNumber(meal.fatG),
      barcode: meal.barcode ?? '',
      photoPath: meal.photoPath,
      sourceFdcId: meal.sourceFdcId,
      id: meal.id,
    );
  }

  void setExistingPhotoUrl(String url) => emit(state.copyWith(existingPhotoUrl: url));

  /// What he types. The fields mirror this state, so a value that came back
  /// from a lookup and a value he typed are the same thing to the save.
  void setNameAr(String value) => emit(state.copyWith(nameAr: value));
  void setNameEn(String value) => emit(state.copyWith(nameEn: value));
  void setKcal(String value) => emit(state.copyWith(kcal: value));
  void setProtein(String value) => emit(state.copyWith(protein: value));
  void setCarbs(String value) => emit(state.copyWith(carbs: value));
  void setFat(String value) => emit(state.copyWith(fat: value));
  void setBarcode(String value) => emit(state.copyWith(barcode: value));

  void pickPhoto(Uint8List bytes, String extension) =>
      emit(state.copyWith(photoBytes: bytes, pendingExtension: extension));

  /// Fills the numbers from a barcode, in whichever language the product's name
  /// is written in. Returns the sentence to show when it did not go.
  Future<String?> lookUpBarcode(
    String code, {
    required Future<BarcodeProduct?> Function(String code) lookup,
    required String notFoundMessage,
    required String failedMessage,
  }) async {
    final trimmed = code.trim();
    if (trimmed.isEmpty) return null;
    emit(state.copyWith(lookingUp: true));
    try {
      final product = await lookup(trimmed);
      if (isClosed) return null;
      if (product == null) {
        emit(state.copyWith(lookingUp: false));
        return notFoundMessage;
      }
      emit(_fromProduct(product).copyWith(lookingUp: false));
      return null;
    } catch (error) {
      AppLog.warn('meal_editor', error, StackTrace.current);
      if (isClosed) return null;
      emit(state.copyWith(lookingUp: false));
      return failedMessage;
    }
  }

  MealEditorState _fromProduct(BarcodeProduct product) {
    final looksArabic = RegExp(r'[\u0600-\u06FF]').hasMatch(product.name);
    final arabicName = looksArabic ? product.name : state.nameAr;
    final englishName = looksArabic
        ? (state.nameEn.trim().isEmpty ? product.name : state.nameEn)
        : product.name;
    return state.copyWith(
      barcode: product.barcode,
      nameAr: arabicName,
      nameEn: englishName,
      kcal: product.kcalPer100g == null
          ? state.kcal
          : writeMealNumber(product.kcalPer100g!),
      protein: product.proteinPer100g == null
          ? state.protein
          : writeMealNumber(product.proteinPer100g!),
      carbs:
          product.carbsPer100g == null ? state.carbs : writeMealNumber(product.carbsPer100g!),
      fat: product.fatPer100g == null ? state.fat : writeMealNumber(product.fatPer100g!),
    );
  }

  /// Fills the fields from a catalogue row he picked.
  void applyCatalogue(CatalogueFood food) {
    emit(state.copyWith(
      nameEn: food.nameEn,
      nameAr: food.nameAr != null && food.nameAr!.trim().isNotEmpty
          ? food.nameAr!
          : state.nameAr,
      kcal: writeMealNumber(food.kcal),
      protein: writeMealNumber(food.proteinG),
      carbs: writeMealNumber(food.carbsG),
      fat: writeMealNumber(food.fatG),
      sourceFdcId: food.fdcId,
    ));
  }

  /// The rules about what a meal needs, and how a typed number is read, are the
  /// form's (meal_form.dart); this reports what it refuses.
  Future<MealSaveOutcome> save(MealsRepository repository) async {
    if (state.saving) return MealSaveOutcome.failed;
    final form = MealForm(
      id: state.id,
      nameEn: state.nameEn,
      nameAr: state.nameAr,
      kcal: state.kcal,
      protein: state.protein,
      carbs: state.carbs,
      fat: state.fat,
      barcode: state.barcode,
      photoPath: state.photoPath,
      sourceFdcId: state.sourceFdcId,
    );
    switch (form.problem) {
      case MealFormProblem.needsName:
        return MealSaveOutcome.needsName;
      case MealFormProblem.needsCalories:
        return MealSaveOutcome.needsCalories;
      case null:
        break;
    }
    emit(state.copyWith(saving: true));
    try {
      var uploaded = state.photoPath;
      final bytes = state.photoBytes;
      if (bytes != null) {
        uploaded = await repository.uploadPhoto(
          bytes: bytes,
          extension: state.pendingExtension ?? 'jpg',
        );
      }
      await repository.saveMeal(form.toDraft(uploadedPhotoPath: uploaded));
      if (isClosed) return MealSaveOutcome.failed;
      emit(state.copyWith(saving: false));
      return MealSaveOutcome.saved;
    } catch (error, stack) {
      AppLog.warn('meal_editor', error, stack);
      if (isClosed) return MealSaveOutcome.failed;
      emit(state.copyWith(saving: false));
      return MealSaveOutcome.failed;
    }
  }
}

/// The shared food catalogue as the sheet shows it: the rows, and whether the
/// last search is still in the air.
class CatalogueSearchState {
  const CatalogueSearchState({
    this.foods = const [],
    this.pool = const [],
    this.loading = true,
    this.failure,
    this.shelf = 'all',
  });

  final List<CatalogueFood> foods;

  /// Every row the sheet holds: the catalogue's own first page and one page per
  /// shelf, read once when it opens. A shelf narrows this on the phone, so
  /// picking one asks the server nothing.
  final List<CatalogueFood> pool;

  final bool loading;
  final Object? failure;
  final String shelf;

  CatalogueSearchState copyWith({
    List<CatalogueFood>? foods,
    List<CatalogueFood>? pool,
    bool? loading,
    Object? failure,
    bool clearFailure = false,
    String? shelf,
  }) =>
      CatalogueSearchState(
        foods: foods ?? this.foods,
        pool: pool ?? this.pool,
        loading: loading ?? this.loading,
        failure: clearFailure ? null : (failure ?? this.failure),
        shelf: shelf ?? this.shelf,
      );
}

class CatalogueSearchCubit extends Cubit<CatalogueSearchState> {
  CatalogueSearchCubit({required this.search}) : super(const CatalogueSearchState());

  final Future<List<CatalogueFood>> Function(String query) search;

  /// The last search wins: a slower answer to an older query must not land on
  /// top of a newer one.
  int _ask = 0;

  /// Fills the pool, then shows it: what the sheet opens on, so the coach sees
  /// food before he types and every shelf has rows under it.
  Future<void> loadPool() async {
    final mine = ++_ask;
    emit(state.copyWith(loading: true, clearFailure: true));
    final answers = await Future.wait<List<CatalogueFood>>([
      for (final query in ['', ...FoodCategory.shelves.map((s) => s.seed)])
        search(query).catchError((Object _) => const <CatalogueFood>[]),
    ]);
    if (isClosed || mine != _ask) return;
    final seen = <String>{};
    final loaded = <CatalogueFood>[
      for (final rows in answers)
        for (final row in rows)
          if (seen.add('${row.nameEn}|${row.nameAr ?? ''}')) row,
    ]..sort((a, b) => a.nameEn.toLowerCase().compareTo(b.nameEn.toLowerCase()));
    emit(state.copyWith(
      pool: loaded,
      foods: _keepTo(loaded),
      loading: false,
      clearFailure: true,
    ));
  }

  /// A shelf, or "all": pure filtering of what the sheet already holds.
  void selectShelf(String id) => emit(state.copyWith(
        shelf: id,
        foods: _ofShelf(state.pool, id),
        clearFailure: true,
      ));

  List<CatalogueFood> _keepTo(List<CatalogueFood> rows) =>
      _ofShelf(rows, state.shelf);

  static List<CatalogueFood> _ofShelf(List<CatalogueFood> rows, String shelf) =>
      shelf == 'all'
          ? rows
          : rows
              .where((row) =>
                  FoodCategory.shelfOf(row.nameEn, nameAr: row.nameAr) == shelf)
              .toList(growable: false);

  Future<void> run(String query) async {
    final mine = ++_ask;
    emit(state.copyWith(loading: true, clearFailure: true));
    try {
      final foods = await search(query);
      if (isClosed || mine != _ask) return;
      emit(state.copyWith(foods: _keepTo(foods), loading: false, clearFailure: true));
    } catch (error) {
      if (isClosed || mine != _ask) return;
      emit(state.copyWith(failure: error, loading: false));
    }
  }
}
