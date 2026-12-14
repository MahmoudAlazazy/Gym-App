import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/utils/week_days.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

/// The week strip and the chart axis read the day from the date itself, so the
/// only thing that can go wrong quietly is the mapping from a real date to a
/// column. These pin it to two dates whose weekday anyone can check.
void main() {
  test('16 December 2026 lands on Wednesday', () {
    expect(WeekDays.indexOf(DateTime(2026, 12, 16)), 3);
  });

  test('14 December 2026 lands on Monday', () {
    expect(WeekDays.indexOf(DateTime(2026, 12, 14)), 1);
  });

  test('Sunday folds to the first column, Saturday to the last', () {
    expect(WeekDays.indexOf(DateTime(2026, 12, 20)), 0);
    expect(WeekDays.indexOf(DateTime(2026, 12, 19)), 6);
  });

  test('a date and its column give the same label', () async {
    final l = await AppLocalizations.delegate.load(const Locale('ar'));
    expect(WeekDays.shortFor(l, DateTime(2026, 12, 16)), l.weekdayWed);
    expect(WeekDays.short(l, WeekDays.indexOf(DateTime(2026, 12, 16))),
        WeekDays.shortFor(l, DateTime(2026, 12, 16)));
  });
}
