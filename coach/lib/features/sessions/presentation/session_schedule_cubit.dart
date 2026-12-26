import 'package:flutter/material.dart' show TimeOfDay;
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/utils/app_clock.dart';
import '../../clients/domain/coach_client.dart';
import '../domain/coach_session.dart';
import '../domain/session_booking.dart';

/// The two lists the screen needs, each owned by the feature that holds it.
/// They are interfaces so a test can stand in for the repositories.
abstract interface class ScheduleClientSource {
  Future<void> load();
  List<CoachClient> get clients;
}

abstract interface class ScheduleSessionSource {
  Future<void> load();
  List<CoachSession> get sessions;
  Future<bool> book(SessionBooking booking);
}

/// What booking a session ended in, in the screen's words.
enum ScheduleResult { saved, needsClient, needsFutureTime, failed }

/// The booking being filled in: who, when, for how long, and where.
class SessionScheduleState {
  const SessionScheduleState({
    this.clients = const [],
    this.workouts = const [],
    this.loading = true,
    this.failure,
    this.clientId,
    this.date,
    this.time,
    this.minutes = 60,
    this.workout,
    this.online = false,
    this.saving = false,
  });

  final List<CoachClient> clients;
  final List<CoachSession> workouts;
  final bool loading;
  final Object? failure;
  final String? clientId;
  final DateTime? date;
  final TimeOfDay? time;
  final int minutes;
  final CoachSession? workout;
  final bool online;
  final bool saving;

  SessionScheduleState copyWith({
    List<CoachClient>? clients,
    List<CoachSession>? workouts,
    bool? loading,
    Object? failure,
    bool clearFailure = false,
    String? clientId,
    DateTime? date,
    TimeOfDay? time,
    int? minutes,
    CoachSession? workout,
    bool clearWorkout = false,
    bool? online,
    bool? saving,
  }) =>
      SessionScheduleState(
        clients: clients ?? this.clients,
        workouts: workouts ?? this.workouts,
        loading: loading ?? this.loading,
        failure: clearFailure ? null : (failure ?? this.failure),
        clientId: clientId ?? this.clientId,
        date: date ?? this.date,
        time: time ?? this.time,
        minutes: minutes ?? this.minutes,
        workout: clearWorkout ? null : (workout ?? this.workout),
        online: online ?? this.online,
        saving: saving ?? this.saving,
      );
}

/// Putting one of the coach's sessions on a client's calendar.
///
/// The lists come from the cubits that own them; the booking's rules are
/// [SessionBooking]'s. What is here is the choice being made, and the write.
class SessionScheduleCubit extends Cubit<SessionScheduleState> {
  SessionScheduleCubit({
    required this.clients,
    required this.sessions,
    DateTime Function()? now,
  })  : _now = now ?? AppClock.now,
        super(_initial((now ?? AppClock.now)()));

  final ScheduleClientSource clients;
  final ScheduleSessionSource sessions;

  /// The clock, so a test can stand at a fixed moment.
  final DateTime Function() _now;

  /// Opens on the next full hour, so the coach lands on a time he could book
  /// instead of one that has already passed.
  static SessionScheduleState _initial(DateTime now) => SessionScheduleState(
        date: DateTime(now.year, now.month, now.day),
        time: TimeOfDay(hour: (now.hour + 1) % 24, minute: 0),
      );

  Future<void> load() async {
    emit(state.copyWith(loading: true, clearFailure: true));
    try {
      await clients.load();
      await sessions.load();
      emit(state.copyWith(
        clients: clients.clients,
        workouts: sessions.sessions,
        loading: false,
        clearFailure: true,
      ));
    } catch (error) {
      emit(state.copyWith(loading: false, failure: error));
    }
  }

  void selectClient(String id) => emit(state.copyWith(clientId: id));
  void setDate(DateTime date) => emit(state.copyWith(date: date));
  void setTime(TimeOfDay time) => emit(state.copyWith(time: time));
  void setMinutes(int minutes) => emit(state.copyWith(minutes: minutes));
  void selectWorkout(CoachSession? workout) => workout == null
      ? emit(state.copyWith(clearWorkout: true))
      : emit(state.copyWith(workout: workout));
  void setOnline(bool online) => emit(state.copyWith(online: online));

  /// Books it. The rules — a client, a time that has not passed — are the
  /// domain's; this reports what they said rather than re-deciding it.
  Future<ScheduleResult> schedule({
    required String onlineLabel,
    required String gymLabel,
    required String notes,
  }) async {
    if (state.saving) return ScheduleResult.failed;
    final booking = SessionBooking(
      clientId: state.clientId,
      day: state.date ?? _now(),
      start: state.time ?? TimeOfDay.fromDateTime(_now()),
      minutes: state.minutes,
      workoutId: state.workout?.id,
      location: state.online ? onlineLabel : gymLabel,
      notes: notes.trim(),
    );
    switch (booking.problem(now: _now)) {
      case BookingProblem.needsClient:
        return ScheduleResult.needsClient;
      case BookingProblem.needsFutureTime:
        return ScheduleResult.needsFutureTime;
      case null:
        break;
    }
    emit(state.copyWith(saving: true));
    try {
      final booked = await sessions.book(booking);
      emit(state.copyWith(saving: false));
      return booked ? ScheduleResult.saved : ScheduleResult.failed;
    } catch (_) {
      emit(state.copyWith(saving: false));
      return ScheduleResult.failed;
    }
  }
}
