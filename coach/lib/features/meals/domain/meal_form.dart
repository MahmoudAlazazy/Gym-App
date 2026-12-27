import 'coach_meal.dart';

/// What the meal form holds, and what it refuses.
///
/// The editor kept this in its own state: the name check, the calorie check and
/// the same comma-and-parse expression four times, one per number field. Those
/// rules are not the form's to invent - a meal without a name or without calories
/// cannot be saved - so they live here, where a test can call them.

/// Reads a number a person typed on an Arabic or an English keyboard.
///
/// The decimal separator is a comma in Arabic and a point in English, and the
/// digits may be Arabic-Indic (٠١٢). A field the coach left empty is null, not
/// zero: zero calories is a claim, an empty box is not.
double? readMealNumber(String text) {
  final trimmed = text.trim();
  if (trimmed.isEmpty) return null;
  final buffer = StringBuffer();
  for (final rune in trimmed.runes) {
    // Arabic-Indic digits ٠..٩ and the extended ۰..۹ both mean 0..9 here.
    if (rune >= 0x0660 && rune <= 0x0669) {
      buffer.writeCharCode(0x30 + (rune - 0x0660));
    } else if (rune >= 0x06F0 && rune <= 0x06F9) {
      buffer.writeCharCode(0x30 + (rune - 0x06F0));
    } else if (rune == 0x066B) {
      // The Arabic decimal separator.
      buffer.write('.');
    } else {
      buffer.writeCharCode(rune);
    }
  }
  return double.tryParse(buffer.toString().replaceAll(',', '.'));
}

/// The numbers as the field shows them: a whole number without a trailing .0.
String writeMealNumber(double? value) {
  if (value == null) return '';
  final rounded = value.roundToDouble();
  return value == rounded ? rounded.toInt().toString() : value.toString();
}

/// Why a meal cannot be saved yet.
enum MealFormProblem { needsName, needsCalories }

/// One meal as the editor holds it.
class MealForm {
  MealForm({
    this.nameEn = '',
    this.nameAr = '',
    this.kcal = '',
    this.protein = '',
    this.carbs = '',
    this.fat = '',
    this.barcode = '',
    this.photoPath,
    this.sourceFdcId,
    this.id,
  });

  String nameEn;
  String nameAr;
  String kcal;
  String protein;
  String carbs;
  String fat;
  String barcode;
  String? photoPath;
  int? sourceFdcId;
  String? id;

  /// What is missing, or null when the meal can be saved. The name is checked
  /// first: a meal with no name has nothing to list it by.
  MealFormProblem? get problem {
    if (nameEn.trim().isEmpty && nameAr.trim().isEmpty) return MealFormProblem.needsName;
    if (readMealNumber(kcal) == null) return MealFormProblem.needsCalories;
    return null;
  }

  /// The row the API stores. A meal named only in Arabic keeps that name as its
  /// English one too, so a list sorted by name is never blank.
  CoachMealDraft toDraft({String? uploadedPhotoPath}) {
    final english = nameEn.trim();
    final arabic = nameAr.trim();
    return CoachMealDraft(
      id: id,
      nameEn: english.isEmpty ? arabic : english,
      nameAr: arabic,
      kcal: readMealNumber(kcal) ?? 0,
      proteinG: readMealNumber(protein),
      carbsG: readMealNumber(carbs),
      fatG: readMealNumber(fat),
      photoPath: _path(uploadedPhotoPath ?? photoPath),
      barcode: barcode.trim().isEmpty ? null : barcode.trim(),
      sourceFdcId: sourceFdcId,
    );
  }

  String? _path(String? value) => (value == null || value.isEmpty) ? null : value;
}
