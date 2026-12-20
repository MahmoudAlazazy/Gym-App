/// The daily water reminders on the phone. The screen asks for permission and
/// re-arms them; it does not know how they are scheduled.
abstract class WaterReminders {
  Future<bool> askOnFirstRun();

  Future<void> sync({
    required int cups,
    required int goal,
    DateTime? now,
  });
}
