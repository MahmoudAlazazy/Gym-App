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
    this.hasMore = false,
    this.loadingMore = false,
    this.page = 1,
  });

  final List<CoachClient> clients;

  /// Whether the roster has another page after the ones already read.
  final bool hasMore;

  /// A page is on its way: the list says so at its foot instead of jumping.
  final bool loadingMore;

  /// How many pages have been read, so the next one is asked for by number.
  final int page;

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

  /// The first page, or the whole roster when the repository cannot page.
  Future<void> load() async {
    if (state.busy) return;
    emit(ClientsState(
        clients: state.clients, query: state.query, busy: true, hasMore: state.hasMore));
    try {
      if (_repo is PagedClientsRepository) {
        final paged = _repo as PagedClientsRepository;
        final page = await paged.loadClientsPage(page: 1, limit: _pageSize);
        emit(ClientsState(
            clients: page.items, query: state.query, hasMore: page.hasMore, page: 1));
        return;
      }
      emit(ClientsState(clients: await _repo.loadClients(), query: state.query));
    } catch (error) {
      emit(ClientsState(
          clients: state.clients, query: state.query, failure: error, hasMore: state.hasMore));
    }
  }

  /// The next page, added to the end of the list.
  ///
  /// Nothing is asked for while the first page is still loading, while another
  /// page is on its way, or once the server has said there is no more.
  Future<void> loadMore() async {
    if (state.busy || state.loadingMore || !state.hasMore) return;
    final page = state.page + 1;
    emit(ClientsState(
      clients: state.clients,
      query: state.query,
      hasMore: state.hasMore,
      loadingMore: true,
      page: state.page,
    ));
    try {
      if (_repo is! PagedClientsRepository) return;
      final next = await (_repo as PagedClientsRepository)
          .loadClientsPage(page: page, limit: _pageSize);
      final seen = {for (final client in state.clients) client.id};
      emit(ClientsState(
        clients: [
          ...state.clients,
          for (final client in next.items)
            if (!seen.contains(client.id)) client,
        ],
        query: state.query,
        hasMore: next.hasMore,
        page: page,
      ));
    } catch (error) {
      // The page did not arrive: the list keeps what it has and can ask again.
      emit(ClientsState(
        clients: state.clients,
        query: state.query,
        hasMore: state.hasMore,
        failure: error,
      ));
    }
  }

  static const int _pageSize = 50;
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
