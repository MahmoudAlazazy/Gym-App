import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/sessions_repository.dart';
import '../domain/coach_session.dart';
import 'session_schedule_cubit.dart';
import 'session_editor_cubit.dart';
import '../domain/session_booking.dart';

/// The coach's sessions as the list draws them.
class SessionsState {
  const SessionsState({
    this.sessions = const [],
    this.busy = false,
    this.failure,
  });

  final List<CoachSession> sessions;
  final bool busy;
  final Object? failure;
}

/// The sessions list's state, and the two actions that change it.
class SessionsCubit extends Cubit<SessionsState>
    implements SessionSaver, ScheduleSessionSource {
  SessionsCubit(this._repo) : super(const SessionsState());

  final SessionsRepository _repo;

  List<CoachSession> get sessions => state.sessions;
  bool get busy => state.busy;
  Object? get failure => state.failure;
  bool get hasFailed => state.failure != null;

  Future<void> load() async {
    if (state.busy) return;
    emit(SessionsState(sessions: state.sessions, busy: true));
    try {
      emit(SessionsState(sessions: await _repo.loadSessions()));
    } catch (error) {
      emit(SessionsState(sessions: state.sessions, failure: error));
    }
  }

  /// Creates or replaces a session. Returns its id, or null when the server
  /// refused it: the caller says what happened, and the list keeps what it had.
  Future<String?> save({
    String? id,
    required String title,
    required String level,
    required List<SessionExercise> exercises,
    String? description,
    int? durationMinutes,
  }) async {
    if (state.busy) return null;
    emit(SessionsState(sessions: state.sessions, busy: true));
    try {
      final savedId = await _repo.saveSession(
        id: id,
        title: title,
        level: level,
        exercises: exercises,
        description: description,
        durationMinutes: durationMinutes,
      );
      emit(SessionsState(sessions: state.sessions));
      return savedId;
    } catch (error) {
      emit(SessionsState(sessions: state.sessions, failure: error));
      return null;
    }
  }

  /// Books an appointment. The rules about who and when are the booking's; this
  /// only carries it to the server and says whether it landed.
  Future<bool> book(SessionBooking booking) async {
    if (state.busy) return false;
    emit(SessionsState(sessions: state.sessions, busy: true));
    try {
      await _repo.scheduleSession(
        clientId: booking.clientId!,
        startsAt: booking.startsAt,
        endsAt: booking.endsAt,
        workoutId: booking.workoutId,
        location: booking.location,
        notes: booking.notes ?? '',
      );
      emit(SessionsState(sessions: state.sessions));
      return true;
    } catch (error) {
      emit(SessionsState(sessions: state.sessions, failure: error));
      return false;
    }
  }

  /// Removes the session from the list only after the server accepted it.
  Future<bool> delete(String id) async {
    if (state.busy) return false;
    emit(SessionsState(sessions: state.sessions, busy: true));
    try {
      await _repo.deleteSession(id);
      emit(SessionsState(
          sessions: state.sessions.where((s) => s.id != id).toList()));
      return true;
    } catch (error) {
      emit(SessionsState(sessions: state.sessions, failure: error));
      return false;
    }
  }
}
