import 'package:gym_app/l10n/generated/app_localizations.dart';

/// One set of day names for the whole app.
///
/// The week strip on the plan and the axis on the progress chart used to carry
/// two different spellings of the same seven days, so the same Wednesday read
/// "أرب" in one place and "أربع" in the other. Both now read the label from
/// here, and both take the day from a real [DateTime] instead of counting
/// columns, so a column can never drift onto the wrong day.
class WeekDays {
  const WeekDays._();

  /// Sunday is 0 through Saturday is 6, the order the chart axis draws in.
  ///
  /// [DateTime.weekday] runs Monday 1 to Sunday 7, so the modulo folds Sunday
  /// onto 0 and leaves the rest in place.
  static int indexOf(DateTime date) => date.weekday % 7;

  /// The short Arabic name for a Sunday-based index.
  static String short(AppLocalizations l, int sundayIndex) =>
      switch (sundayIndex) {
        0 => l.weekdaySun,
        1 => l.weekdayMon,
        2 => l.weekdayTue,
        3 => l.weekdayWed,
        4 => l.weekdayThu,
        5 => l.weekdayFri,
        _ => l.weekdaySat,
      };

  /// The short Arabic name for a real date.
  static String shortFor(AppLocalizations l, DateTime date) =>
      short(l, indexOf(date));

  /// The full name, for a line that has room for it.
  static String full(AppLocalizations l, int sundayIndex) =>
      switch (sundayIndex) {
        0 => l.daySunFull,
        1 => l.dayMonFull,
        2 => l.dayTueFull,
        3 => l.dayWedFull,
        4 => l.dayThuFull,
        5 => l.dayFriFull,
        _ => l.daySatFull,
      };

  static String fullFor(AppLocalizations l, DateTime date) =>
      full(l, indexOf(date));
}
