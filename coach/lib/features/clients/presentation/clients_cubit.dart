import 'package:flutter_bloc/flutter_bloc.dart';

import '../../sessions/presentation/session_schedule_cubit.dart';

import '../data/clients_repository.dart';
import '../domain/client_detail.dart';
import '../domain/coach_client.dart';
import '../domain/nutrition_targets.dart';

/// The coach's client list as the screen draws it.
class ClientsState {
  const ClientsState({
    this.clients = const [],
    this.query = '',
    this.busy = false,
    this.failure,
  });

  final List<CoachClient> clients;

  /// What he typed in the search field, kept here so the screen stays a view.
  final String query;
  final bool busy;
  final Object? failure;
}

/// The client list's state, and the search that filters it.
class ClientsCubit extends Cubit<ClientsState> implements ScheduleClientSource {
  ClientsCubit(this._repo) : super(const ClientsState());

  final ClientsRepository _repo;

  List<CoachClient> get clients => state.clients;
  String get query => state.query;
  bool get busy => state.busy;
  Object? get failure => state.failure;
  bool get hasFailed => state.failure != null;

  List<CoachClient> get filtered {
    final trimmed = state.query.trim().toLowerCase();
    if (trimmed.isEmpty) return state.clients;
    return [
      for (final client in state.clients)
        if (client.name.toLowerCase().contains(trimmed) ||
            (client.planName ?? '').toLowerCase().contains(trimmed) ||
            (client.programTitle ?? '').toLowerCase().contains(trimmed))
          client,
    ];
  }

  int get unreadTotal =>
      state.clients.fold(0, (sum, c) => sum + c.unreadMessages);

  void search(String value) {
    if (value == state.query) return;
    emit(ClientsState(
        clients: state.clients, query: value, busy: state.busy, failure: state.failure));
  }

  Future<void> load() async {
    if (state.busy) return;
    emit(ClientsState(clients: state.clients, query: state.query, busy: true));
    try {
      emit(ClientsState(
          clients: await _repo.loadClients(), query: state.query));
    } catch (error) {
      emit(ClientsState(
          clients: state.clients, query: state.query, failure: error));
    }
  }
}

/// One client's page: his answers, his program, his sessions and his meals.
class ClientDetailState {
  const ClientDetailState({
    this.detail,
    this.busy = false,
    this.failure,
  });

  final ClientDetail? detail;
  final bool busy;
  final Object? failure;
}

/// One client's page's state, and the two actions that change it.
class ClientDetailCubit extends Cubit<ClientDetailState> {
  ClientDetailCubit(this._repo, this.clientId) : super(const ClientDetailState());

  final ClientsRepository _repo;
  final String clientId;

  ClientDetail? get detail => state.detail;
  bool get busy => state.busy;
  Object? get failure => state.failure;
  bool get hasFailed => state.failure != null;

  Future<void> load() async {
    if (state.busy) return;
    emit(ClientDetailState(detail: state.detail, busy: true));
    try {
      emit(ClientDetailState(detail: await _repo.loadDetail(clientId)));
    } catch (error) {
      emit(ClientDetailState(detail: state.detail, failure: error));
    }
  }

  /// Takes the picture off a check-in, then reads the page again so the card
  /// stops showing it. The entry and its numbers stay.
  Future<bool> removeMealPhoto(String mealId) async {
    if (state.busy) return false;
    emit(ClientDetailState(detail: state.detail, busy: true));
    try {
      await _repo.removeMealPhoto(clientId, mealId);
      emit(ClientDetailState(detail: await _repo.loadDetail(clientId)));
      return true;
    } catch (error) {
      emit(ClientDetailState(detail: state.detail, failure: error));
      return false;
    }
  }

  /// Approves the numbers the coach confirmed, then reads the page again so the
  /// card shows the target the client is on instead of the suggestion.
  Future<bool> approveTargets(TargetNumbers numbers) async {
    if (state.busy) return false;
    emit(ClientDetailState(detail: state.detail, busy: true));
    try {
      await _repo.approveTargets(clientId, numbers);
      emit(ClientDetailState(detail: await _repo.loadDetail(clientId)));
      return true;
    } catch (error) {
      emit(ClientDetailState(detail: state.detail, failure: error));
      return false;
    }
  }
}
