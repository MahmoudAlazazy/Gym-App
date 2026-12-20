import 'package:fit_club_coach/core/utils/app_clock.dart';
import 'package:flutter_test/flutter_test.dart';

/// The moment a photographed screen is frozen at.
///
/// A screen that says "today", writes a greeting or prints a date used to be
/// photographed at whatever the machine's clock said, so the picture drifted
/// with the calendar and the same code passed one morning and failed the next.
/// Every render test pins the clock here instead, and a golden means the same
/// picture on every run.
final DateTime testMoment = DateTime(2026, 12, 19, 9, 30);

/// Call first in `main()`: pins [AppClock] for every test in the file.
void freezeClock([DateTime? at]) {
  setUp(() => AppClock.freeze(at ?? testMoment));
  tearDown(AppClock.unfreeze);
}
