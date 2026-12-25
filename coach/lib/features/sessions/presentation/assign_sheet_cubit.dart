import 'package:flutter_bloc/flutter_bloc.dart';

import '../../clients/domain/coach_client.dart';
import '../../clients/presentation/clients_cubit.dart';
import '../data/assignments_repository.dart';
import '../domain/coach_session.dart';
import 'sessions_cubit.dart';
import '../../../core/utils/app_clock.dart';

/// What the assign sheet is showing: the two lists, what is picked, and whether
/// it is on its way.
class AssignSheetState {
  const AssignSheetState({
    this.clients = const [],
    this.sessions = const [],
    this.clientId,
    this.sessionId,
    this.date,
    this.loading = true,
    this.saving = false,
    this.failure,
  });

  final List<CoachClient> clients;
  final List<CoachSession> sessions;
  final String? clientId;
  final String? sessionId;
  final DateTime? date;
  final bool loading;
  final bool saving;
  final Object? failure;

  bool get canAssign => clientId != null && sessionId != null && !saving;
}

/// Handing a session to a client on a day.
///
/// The two lists belong to the features that own them, so this asks their cubits
/// rather than reading the API itself; what it owns is the choice the coach is
/// making in the sheet.
class AssignSheetCubit extends Cubit<AssignSheetState> {
  AssignSheetCubit({
    required this.clients,
    required this.sessions,
    required this.assignments,
    this.preselectedClientId,
    DateTime? today,
  }) : super(AssignSheetState(date: today ?? AppClock.now()));

  final ClientsCubit clients;
  final SessionsCubit sessions;
  final AssignmentsRepository assignments;

  /// The client whose own screen opened the sheet.
  final String? preselectedClientId;

  Future<void> load() async {
    emit(AssignSheetState(
      clients: state.clients,
      sessions: state.sessions,
      date: state.date,
      loading: true,
    ));
    try {
      await clients.load();
      await sessions.load();
      final clientList = clients.clients;
      final sessionList = sessions.sessions;
      emit(AssignSheetState(
        clients: clientList,
        sessions: sessionList,
        clientId: preselectedClientId ??
            (clientList.isNotEmpty ? clientList.first.id : null),
        sessionId: sessionList.isNotEmpty ? sessionList.first.id : null,
        date: state.date,
        loading: false,
      ));
    } catch (error) {
      emit(AssignSheetState(
        clients: state.clients,
        sessions: state.sessions,
        date: state.date,
        loading: false,
        failure: error,
      ));
    }
  }

  void selectClient(String id) => emit(_copy(clientId: id, clearFailure: true));

  void selectSession(String id) => emit(_copy(sessionId: id, clearFailure: true));

  void setDate(DateTime date) => emit(_copy(date: date));

  /// Writes the assignment. Returns true when it landed, so the sheet can close
  /// and the screen can say so; the failure stays in the state for the caller to
  /// show.
  Future<bool> assign() async {
    final clientId = state.clientId;
    final sessionId = state.sessionId;
    final date = state.date;
    if (clientId == null || sessionId == null || date == null || state.saving) {
      return false;
    }
    emit(_copy(saving: true, clearFailure: true));
    try {
      await assignments.assign(clientId: clientId, workoutId: sessionId, date: date);
      emit(_copy(saving: false));
      return true;
    } catch (error) {
      emit(_copy(saving: false, failure: error));
      return false;
    }
  }

  AssignSheetState _copy({
    List<CoachClient>? clients,
    List<CoachSession>? sessions,
    String? clientId,
    String? sessionId,
    DateTime? date,
    bool? loading,
    bool? saving,
    Object? failure,
    bool clearFailure = false,
  }) =>
      AssignSheetState(
        clients: clients ?? state.clients,
        sessions: sessions ?? state.sessions,
        clientId: clientId ?? state.clientId,
        sessionId: sessionId ?? state.sessionId,
        date: date ?? state.date,
        loading: loading ?? state.loading,
        saving: saving ?? state.saving,
        failure: clearFailure ? null : (failure ?? state.failure),
      );
}
