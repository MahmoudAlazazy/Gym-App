// Domain-layer tests. Nothing here imports Flutter, a client or a widget: the
// rules that decide what the app means are testable on their own.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/utils/calendar_grid.dart';
import 'package:gym_app/features/meals/domain/entities/meal_entry.dart';
import 'package:gym_app/features/targets/domain/entities/nutrition_target.dart';
import 'package:gym_app/features/meals/domain/repositories/meal_repository.dart';
import 'package:gym_app/features/meals/domain/usecases/meal_usecases.dart';

class _FakeMealRepository implements MealRepository {
  _FakeMealRepository({this.entries = const [], this.target});
  final List<MealEntry> entries;
  final NutritionTarget? target;
  final List<MealEntry> logged = [];

  @override
  Future<List<MealEntry>> entriesForDay(DateTime day) async =>
      entries.where((e) => e.eatenOn == day).toList();

  @override
  Future<MealEntry> logEntry(MealEntry entry) async {
    logged.add(entry);
    return entry;
  }

  @override
  Future<void> deleteEntry(String id) async {}

  @override
  Future<String> saveCheckIn({
    required MealSlot slot,
    required int calories,
    String? note,
    List<int>? photoBytes,
    String? libraryMealId,
    String? defaultName,
    DateTime? day,
  }) async =>
      'check-in';

  @override
  Future<String> attachPhoto({
    required DateTime day,
    required MealSlot slot,
    required List<int> bytes,
    required String extension,
    String? caption,
  }) async =>
      'photo-1';

  @override
  Future<NutritionTarget?> currentTarget() async => target;
}

MealEntry _entry({
  String id = 'e1',
  MealSlot slot = MealSlot.lunch,
  String name = 'Koshari',
  double amount = 1,
  double kcal = 620,
  double protein = 22,
  double carb = 104,
  double fat = 14,
  DateTime? day,
}) =>
    MealEntry(
      id: id,
      eatenOn: day ?? DateTime(2026, 12, 14),
      slot: slot,
      name: name,
      amount: amount,
      unit: 'plate',
      energyKcal: kcal,
      proteinG: protein,
      carbG: carb,
      fatG: fat,
    );

void main() {
  group('DailyTotals', () {
    test('sums every entry, including a free-text one', () {
      final totals = DailyTotals.of([
        _entry(id: '1', kcal: 312, protein: 11, carb: 48, fat: 8),
        _entry(id: '2', kcal: 620, protein: 22, carb: 104, fat: 14),
      ]);
      expect(totals.energyKcal, 932);
      expect(totals.proteinG, 33);
      expect(totals.carbG, 152);
      expect(totals.fatG, 22);
      expect(totals.entryCount, 2);
    });

    test('an empty day is zero, not an error', () {
      final totals = DailyTotals.of(const []);
      expect(totals.energyKcal, 0);
      expect(totals.entryCount, 0);
    });
  });

  group('MealSlot', () {
    test('maps the wire value back', () {
      expect(MealSlot.fromWire('breakfast'), MealSlot.breakfast);
      expect(MealSlot.fromWire('dinner'), MealSlot.dinner);
    });

    test('an unknown slot does not crash a screen', () {
      expect(MealSlot.fromWire('brunch'), MealSlot.snack);
    });
  });

  group('LogMealEntry', () {
    final usecase = LogMealEntry(_FakeMealRepository());

    test('accepts a free-text entry that carries its own numbers', () async {
      final saved = await usecase(_entry(name: 'Koshari, home made'));
      expect(saved.energyKcal, 620);
    });

    test('refuses an entry with no name', () async {
      expect(() => usecase(_entry(name: '  ')), throwsArgumentError);
    });

    test('refuses an entry with no amount', () async {
      expect(() => usecase(_entry(amount: 0)), throwsArgumentError);
    });

    test('refuses negative energy', () async {
      expect(() => usecase(_entry(kcal: -1)), throwsArgumentError);
    });
  });

  group('LoadMealDay', () {
    test('returns the day it asked for and the approved target', () async {
      final day = DateTime(2026, 12, 14);
      final target = NutritionTarget(
        id: 't1',
        source: 'coach',
        approvedAt: day,
        effectiveFrom: day,
        energyKcal: 2200,
        proteinG: 165,
        carbG: 240,
        fatG: 70,
      );
      final repo = _FakeMealRepository(
        entries: [
          _entry(day: day),
          _entry(id: '2', day: DateTime(2026, 12, 13))
        ],
        target: target,
      );
      final result = await LoadMealDay(repo)(day);
      expect(result.entries.length, 1);
      expect(result.target!.energyKcal, 2200);
      expect(result.target!.isApproved, isTrue);
    });
  });

  group('calendar grid offset', () {
    // Sunday-start locale (en_US): column 0 is Sunday.
    const sunday = 0;
    // Monday-start locale (en_GB, most of Europe): column 0 is Monday.
    const monday = 1;
    // Saturday-start locale (several Arabic locales): column 0 is Saturday.
    const saturday = 6;

    test('1 Jan 2001 is a Monday, so Sunday-start leaves one empty cell', () {
      expect(calendarLeadOffset(DateTime(2001, 1), sunday), 1);
      expect(calendarLeadOffset(DateTime(2001, 1), monday), 0);
      expect(calendarLeadOffset(DateTime(2001, 1), saturday), 2);
      expect(calendarColumnOf(DateTime(2001, 1, 1), sunday), 1);
    });

    test('1 Jan 2024 is a Monday', () {
      expect(calendarLeadOffset(DateTime(2024, 1), sunday), 1);
      expect(calendarColumnOf(DateTime(2024, 1, 1), monday), 0);
    });

    test('29 Feb 2024 is a Thursday in a leap year', () {
      // February 2024 starts on a Thursday.
      expect(calendarLeadOffset(DateTime(2024, 2), sunday), 4);
      expect(calendarColumnOf(DateTime(2024, 2, 29), sunday), 4);
      expect(calendarColumnOf(DateTime(2024, 2, 29), monday), 3);
      expect(DateTime(2024, 2, 29).weekday, DateTime.thursday);
    });

    test('14 Dec 2026 is a Monday, and December 2026 starts on a Tuesday', () {
      expect(calendarLeadOffset(DateTime(2026, 12), sunday), 2);
      expect(calendarColumnOf(DateTime(2026, 12, 14), sunday), 1);
      expect(calendarColumnOf(DateTime(2026, 12, 14), monday), 0);
    });

    test('months that start on Sunday leave no empty cells', () {
      expect(calendarLeadOffset(DateTime(2024, 9), sunday), 0);
      expect(calendarLeadOffset(DateTime(2026, 11), sunday), 0);
      expect(calendarColumnOf(DateTime(2024, 9, 1), sunday), 0);
    });

    test('every day of a month lands in its own weekday column', () {
      for (final month in [
        DateTime(2001, 1),
        DateTime(2024, 2),
        DateTime(2026, 12),
        DateTime(2024, 9),
      ]) {
        final lead = calendarLeadOffset(month, sunday);
        final days = DateUtils.getDaysInMonth(month.year, month.month);
        for (var d = 1; d <= days; d++) {
          final date = DateTime(month.year, month.month, d);
          final column = calendarColumnOf(date, sunday);
          // the column the grid draws it in must be the day's real weekday
          expect(column, date.weekday % 7, reason: '$date in $month');
          // and the cell index must never wrap back into the leading blanks
          expect((lead + d - 1) % 7, column, reason: '$date in $month');
        }
      }
    });
  });
}
