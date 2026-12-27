import 'package:fit_club_coach/features/sessions/domain/session_booking.dart';
import 'package:flutter/material.dart' show TimeOfDay;
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime(2026, 12, 25, 9);

  SessionBooking booking({String? clientId = 'c1', int hour = 18}) => SessionBooking(
        clientId: clientId,
        day: DateTime(2026, 12, 26),
        start: TimeOfDay(hour: hour, minute: 30),
        minutes: 45,
      );

  test('an appointment is with someone', () {
    expect(booking(clientId: null).problem(now: () => now), BookingProblem.needsClient);
    expect(booking(clientId: '').problem(now: () => now), BookingProblem.needsClient);
  });

  test('a start that has already passed is not booked', () {
    final past = SessionBooking(
      clientId: 'c1',
      day: DateTime(2026, 12, 25),
      start: const TimeOfDay(hour: 8, minute: 0),
    );
    expect(past.problem(now: () => now), BookingProblem.needsFutureTime);
  });

  test('a booking with a client and a future start is fine', () {
    expect(booking().problem(now: () => now), isNull);
  });

  test('the day and the clock time are one instant, and the end follows the length', () {
    final value = booking();
    expect(value.startsAt, DateTime(2026, 12, 26, 18, 30));
    expect(value.endsAt, DateTime(2026, 12, 26, 19, 15));
  });
}
