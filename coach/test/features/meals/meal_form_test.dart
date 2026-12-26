import 'package:fit_club_coach/features/meals/domain/meal_form.dart';
import 'package:flutter_test/flutter_test.dart';

/// The meal editor's rules, out of the widget: what a typed number means on
/// either keyboard, and what a meal needs before it can be saved.
void main() {
  group('a number a coach typed', () {
    test('a point or a comma is the same decimal separator', () {
      expect(readMealNumber('120.5'), 120.5);
      expect(readMealNumber('120,5'), 120.5);
    });

    test('Arabic-Indic digits are read as numbers', () {
      expect(readMealNumber('١٢٠'), 120);
      expect(readMealNumber('٩٥٫٥'), 95.5);
    });

    test('an empty field is nothing, not zero', () {
      expect(readMealNumber(''), isNull);
      expect(readMealNumber('   '), isNull);
      expect(readMealNumber('abc'), isNull);
    });

    test('a whole number is written without a decimal tail', () {
      expect(writeMealNumber(120), '120');
      expect(writeMealNumber(95.5), '95.5');
      expect(writeMealNumber(null), '');
    });
  });

  group('what a meal needs', () {
    test('a meal with no name in either language is refused first', () {
      final form = MealForm(kcal: '120');
      expect(form.problem, MealFormProblem.needsName);
    });

    test('a named meal with no calories is refused next', () {
      final form = MealForm(nameEn: 'Oats');
      expect(form.problem, MealFormProblem.needsCalories);
    });

    test('a meal named only in Arabic takes that name in English too', () {
      final form = MealForm(nameAr: 'شوفان', kcal: '120');
      final draft = form.toDraft();

      expect(form.problem, isNull);
      expect(draft.nameEn, 'شوفان');
      expect(draft.nameAr, 'شوفان');
    });

    test('an empty optional number is null on the row, not zero', () {
      final form = MealForm(nameEn: 'Oats', kcal: '120');
      final draft = form.toDraft();

      expect(draft.proteinG, isNull);
      expect(draft.kcal, 120);
    });

    test('an empty photo or barcode is null on the row', () {
      final draft = MealForm(nameEn: 'Oats', kcal: '120', photoPath: '', barcode: '  ').toDraft();
      expect(draft.photoPath, isNull);
      expect(draft.barcode, isNull);
    });

    test('an uploaded photo wins over the one already there', () {
      final draft = MealForm(nameEn: 'Oats', kcal: '120', photoPath: 'old.jpg')
          .toDraft(uploadedPhotoPath: 'new.jpg');
      expect(draft.photoPath, 'new.jpg');
    });
  });
}
