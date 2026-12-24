import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/features/home/data/water_reminder.dart';

void main() {
  test('eight slots a day, nine to eleven, every two hours', () {
    final now = DateTime(2026, 12, 16, 8);
    final at = WaterReminder.slots(cups: 0, goal: 8, now: now);
    final today = at.where((d) => d.day == 16).map((d) => d.hour).toList();
    expect(today, [9, 11, 13, 15, 17, 19, 21, 23]);
    expect(WaterReminder.hours.length, 8);
  });

  test('a slot already gone is not armed again', () {
    final now = DateTime(2026, 12, 16, 16, 30);
    final at = WaterReminder.slots(cups: 0, goal: 8, now: now);
    final today = at.where((d) => d.day == 16).map((d) => d.hour).toList();
    expect(today, [17, 19, 21, 23]);
  });

  test('the goal ends today and tomorrow is armed again', () {
    final now = DateTime(2026, 12, 16, 14);
    final at = WaterReminder.slots(cups: 8, goal: 8, now: now);
    expect(at.where((d) => d.day == 16), isEmpty, reason: 'today is done');
    expect(at.where((d) => d.day == 17).length, 8,
        reason: 'tomorrow starts fresh');
  });

  test('the horizon is a week, so a closed app still has the rest of it', () {
    // Two days meant the reminders went quiet for anyone who did not open the
    // app over a weekend; a reminder that needs the app opened is not one.
    final now = DateTime(2026, 12, 16, 8);
    final at = WaterReminder.slots(cups: 0, goal: 8, now: now);
    expect(at.map((d) => d.day).toSet(), {16, 17, 18, 19, 20, 21, 22});
    expect(at.length, WaterReminder.hours.length * WaterReminder.horizonDays);
  });
}
