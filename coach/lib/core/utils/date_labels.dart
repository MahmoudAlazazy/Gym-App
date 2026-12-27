import '../../l10n/generated/app_localizations.dart';
import 'app_clock.dart';

/// How the app writes a date: "النهاردة", "بكرة", or "14 ديسمبر".
///
/// The words come from the app's own strings, so the same date reads correctly
/// in Arabic and in English, and no date is ever written as a bare number where
/// a person reads it.
abstract final class DateLabels {
  static String day(AppLocalizations l, DateTime date) {
    final now = AppClock.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(date.year, date.month, date.day);
    final diff = day.difference(today).inDays;
    if (diff == 0) return l.today;
    if (diff == 1) return l.tomorrow;
    if (diff == -1) return l.yesterday;
    return short(l, date);
  }

  /// "14 ديسمبر"
  static String short(AppLocalizations l, DateTime date) =>
      '${date.day} ${month(l, date.month)}';

  static String month(AppLocalizations l, int month) => switch (month) {
        1 => l.month1,
        2 => l.month2,
        3 => l.month3,
        4 => l.month4,
        5 => l.month5,
        6 => l.month6,
        7 => l.month7,
        8 => l.month8,
        9 => l.month9,
        10 => l.month10,
        11 => l.month11,
        _ => l.month12,
      };

  /// "18:30"
  static String time(DateTime date) =>
      '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';

  /// Monday-first, matching how the database numbers weekdays.
  static String weekday(AppLocalizations l, int weekday) => switch (weekday) {
        1 => l.weekdayMon,
        2 => l.weekdayTue,
        3 => l.weekdayWed,
        4 => l.weekdayThu,
        5 => l.weekdayFri,
        6 => l.weekdaySat,
        _ => l.weekdaySun,
      };
}
