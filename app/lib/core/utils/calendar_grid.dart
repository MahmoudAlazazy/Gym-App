/// Where a month starts in a calendar grid.
///
/// The grid is seven columns. Column 0 is whatever the locale calls the first
/// day of the week, so a Sunday-start locale puts Sunday in column 0 and a
/// Monday-start locale puts Monday there. This returns how many empty cells
/// come before day 1.
///
/// It is a pure function on purpose: an off-by-one here moves every date in the
/// grid, and on a date of birth that is a wrong record nobody notices. The
/// unit test next to it pins the known anchors.
int calendarLeadOffset(DateTime month, int firstDayOfWeekIndex) {
  // DateTime.weekday is 1 (Monday) .. 7 (Sunday). Shift it to 0 (Sunday) .. 6
  // so it lines up with the column index the locale uses.
  final columnOfFirst = DateTime(month.year, month.month, 1).weekday % 7;
  return (columnOfFirst - firstDayOfWeekIndex) % 7;
}

/// The column index (0..6) a given day falls in, for a month grid.
int calendarColumnOf(DateTime day, int firstDayOfWeekIndex) =>
    (day.day - 1 + calendarLeadOffset(day, firstDayOfWeekIndex)) % 7;
