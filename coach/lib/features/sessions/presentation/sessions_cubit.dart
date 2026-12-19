import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/sessions_repository.dart';
import '../domain/coach_session.dart';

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
class SessionsCubit extends Cubit<SessionsState> {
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
