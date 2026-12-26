import 'package:flutter/material.dart' show TimeOfDay;

import '../../../core/utils/app_clock.dart';

/// Why an appointment cannot be booked yet.
enum BookingProblem {
  /// No client chosen: an appointment is with someone.
  needsClient,

  /// The start is now or already past: the calendar is for what is coming.
  needsFutureTime,
}

/// One appointment as the coach is setting it: who, which day, what time, how
/// long, and where.
///
/// The screen held these rules between two `if`s in its save method: no client,
/// no booking, and a start that has already passed is not a booking either. The
/// end of an appointment was never a rule at all - it is the start plus the
/// length - so it is computed here instead of being derived twice.
class SessionBooking {
  const SessionBooking({
    this.clientId,
    required this.day,
    required this.start,
    this.minutes = 60,
    this.workoutId,
    this.location,
    this.notes,
  });

  final String? clientId;
  final DateTime day;
  final TimeOfDay start;
  final int minutes;
  final String? workoutId;
  final String? location;
  final String? notes;

  /// The day and the clock time as one instant, on the phone's own calendar.
  DateTime get startsAt =>
      DateTime(day.year, day.month, day.day, start.hour, start.minute);

  DateTime get endsAt => startsAt.add(Duration(minutes: minutes));

  /// What is missing, or null when this can be booked.
  BookingProblem? problem({DateTime Function()? now}) {
    if (clientId == null || clientId!.isEmpty) return BookingProblem.needsClient;
    if (!startsAt.isAfter((now ?? AppClock.now)())) return BookingProblem.needsFutureTime;
    return null;
  }
}
