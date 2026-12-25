import 'package:fit_club_coach/features/clients/domain/coach_client.dart';
import 'package:fit_club_coach/features/sessions/domain/coach_session.dart';
import 'package:fit_club_coach/features/sessions/domain/session_booking.dart';
import 'package:fit_club_coach/features/sessions/presentation/session_schedule_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Two lists and a write, without the repositories behind them.
class _Clients implements ScheduleClientSource {
  _Clients(this._list);

  final List<CoachClient> _list;
  int loads = 0;
  Object? throwOnLoad;

  @override
  List<CoachClient> get clients => _list;

  @override
  Future<void> load() async {
    loads++;
    if (throwOnLoad != null) throw throwOnLoad!;
  }
}

class _Sessions implements ScheduleSessionSource {
  _Sessions(this._list, {this.books = true});

  final List<CoachSession> _list;
  final bool books;
  int loads = 0;
  SessionBooking? booked;

  @override
  List<CoachSession> get sessions => _list;

  @override
  Future<void> load() async => loads++;

  @override
  Future<bool> book(SessionBooking booking) async {
    booked = booking;
    return books;
  }
}

/// A fixed moment: 10:20 on a Tuesday, so the next full hour is 11:00.
final _now = DateTime(2026, 3, 10, 10, 20);

SessionScheduleCubit _cubit({
  _Clients? clients,
  _Sessions? sessions,
  DateTime Function()? now,
}) =>
    SessionScheduleCubit(
      clients: clients ?? _Clients(const [CoachClient(id: 'c1', fullName: 'Sam')]),
      sessions: sessions ?? _Sessions(const []),
      now: now ?? () => _now,
    );

void main() {
  test('opens on today and the next full hour', () async {
    final cubit = _cubit();
    expect(cubit.state.date, DateTime(2026, 3, 10));
    expect(cubit.state.time, const TimeOfDay(hour: 11, minute: 0));
    expect(cubit.state.minutes, 60);
    expect(cubit.state.online, isFalse);
    expect(cubit.state.loading, isTrue);
    await cubit.close();
  });

  test('load fills both lists from the features that own them', () async {
    final clients = _Clients(const [CoachClient(id: 'c1', fullName: 'Sam')]);
    final sessions = _Sessions(const [CoachSession(id: 's1', title: 'Push')]);
    final cubit = _cubit(clients: clients, sessions: sessions);
    await cubit.load();
    expect(clients.loads, 1);
    expect(sessions.loads, 1);
    expect(cubit.state.clients.single.fullName, 'Sam');
    expect(cubit.state.workouts.single.title, 'Push');
    expect(cubit.state.loading, isFalse);
    expect(cubit.state.failure, isNull);
    await cubit.close();
  });

  test('a load that fails keeps the error instead of an empty list', () async {
    final clients = _Clients(const [])..throwOnLoad = StateError('down');
    final cubit = _cubit(clients: clients);
    await cubit.load();
    expect(cubit.state.failure, isA<StateError>());
    expect(cubit.state.loading, isFalse);
    await cubit.close();
  });

  test('a booking with no client is refused before anything is written', () async {
    final sessions = _Sessions(const []);
    final cubit = _cubit(sessions: sessions);
    await cubit.load();
    final result = await cubit.schedule(
      onlineLabel: 'Online',
      gymLabel: 'At the gym',
      notes: '',
    );
    expect(result, ScheduleResult.needsClient);
    expect(sessions.booked, isNull);
    await cubit.close();
  });

  test('a start that has passed is refused', () async {
    final sessions = _Sessions(const []);
    final cubit = _cubit(sessions: sessions);
    await cubit.load();
    cubit
      ..selectClient('c1')
      ..setTime(const TimeOfDay(hour: 9, minute: 0));
    final result = await cubit.schedule(
      onlineLabel: 'Online',
      gymLabel: 'At the gym',
      notes: '',
    );
    expect(result, ScheduleResult.needsFutureTime);
    expect(sessions.booked, isNull);
    await cubit.close();
  });

  test('a good booking carries who, when, how long, where and the notes', () async {
    final sessions = _Sessions(const [CoachSession(id: 's1', title: 'Push')]);
    final cubit = _cubit(sessions: sessions);
    await cubit.load();
    cubit
      ..selectClient('c1')
      ..setMinutes(45)
      ..setOnline(true)
      ..selectWorkout(const CoachSession(id: 's1', title: 'Push'));
    final result = await cubit.schedule(
      onlineLabel: 'Online',
      gymLabel: 'At the gym',
      notes: '  bring bands  ',
    );
    expect(result, ScheduleResult.saved);
    final booking = sessions.booked!;
    expect(booking.clientId, 'c1');
    expect(booking.startsAt, DateTime(2026, 3, 10, 11, 0));
    expect(booking.endsAt, DateTime(2026, 3, 10, 11, 45));
    expect(booking.location, 'Online');
    expect(booking.workoutId, 's1');
    expect(booking.notes, 'bring bands');
    expect(cubit.state.saving, isFalse);
    await cubit.close();
  });

  test('a write the server turns down reports a failure and clears saving', () async {
    final sessions = _Sessions(const [], books: false);
    final cubit = _cubit(sessions: sessions);
    await cubit.load();
    cubit.selectClient('c1');
    final result = await cubit.schedule(
      onlineLabel: 'Online',
      gymLabel: 'At the gym',
      notes: '',
    );
    expect(result, ScheduleResult.failed);
    expect(cubit.state.saving, isFalse);
    await cubit.close();
  });

  test('picking no workout clears the one chosen before', () async {
    final cubit = _cubit();
    cubit.selectWorkout(const CoachSession(id: 's1', title: 'Push'));
    expect(cubit.state.workout?.id, 's1');
    cubit.selectWorkout(null);
    expect(cubit.state.workout, isNull);
    await cubit.close();
  });
}
