import 'package:fit_club_coach/features/clients/data/clients_repository.dart';
import 'package:fit_club_coach/features/clients/domain/client_detail.dart';
import 'package:fit_club_coach/features/clients/domain/coach_client.dart';
import 'package:fit_club_coach/features/clients/domain/nutrition_targets.dart';
import 'package:fit_club_coach/features/clients/presentation/clients_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

/// A roster that pages, with the pages a test decides.
class _Paged implements ClientsRepository, PagedClientsRepository {
  _Paged(this.pages);

  final List<ClientsPage> pages;
  final List<int> asked = [];

  @override
  Future<List<CoachClient>> loadClients() async => pages.first.items;

  @override
  Future<ClientsPage> loadClientsPage({int page = 1, int limit = 50}) async {
    asked.add(page);
    if (page - 1 >= pages.length) return const ClientsPage(items: []);
    return pages[page - 1];
  }

  @override
  Future<ClientDetail> loadDetail(String clientId) => throw UnimplementedError();

  @override
  Future<void> approveTargets(String clientId, TargetNumbers numbers) async {}

  @override
  Future<void> removeMealPhoto(String clientId, String mealId) async {}
}

CoachClient _client(String id) => CoachClient(id: id, fullName: id);

void main() {
  test('the first page is the roster until another is asked for', () async {
    final repo = _Paged([
      ClientsPage(items: [_client('a'), _client('b')], hasMore: true),
      ClientsPage(items: [_client('c')]),
    ]);
    final cubit = ClientsCubit(repo);
    await cubit.load();
    expect(cubit.state.clients.map((c) => c.id), ['a', 'b']);
    expect(cubit.state.hasMore, isTrue);
    expect(repo.asked, [1]);
    await cubit.close();
  });

  test('scrolling to the end adds the next page', () async {
    final repo = _Paged([
      ClientsPage(items: [_client('a'), _client('b')], hasMore: true),
      ClientsPage(items: [_client('c')]),
    ]);
    final cubit = ClientsCubit(repo);
    await cubit.load();
    await cubit.loadMore();
    expect(cubit.state.clients.map((c) => c.id), ['a', 'b', 'c']);
    expect(cubit.state.hasMore, isFalse);
    expect(cubit.state.loadingMore, isFalse);
    await cubit.close();
  });

  test('nothing more is asked for once the server says there is no more', () async {
    final repo = _Paged([
      ClientsPage(items: [_client('a')]),
    ]);
    final cubit = ClientsCubit(repo);
    await cubit.load();
    await cubit.loadMore();
    await cubit.loadMore();
    expect(repo.asked, [1]);
    await cubit.close();
  });

  test('a client already on the list is never added twice', () async {
    final repo = _Paged([
      ClientsPage(items: [_client('a')], hasMore: true),
      ClientsPage(items: [_client('a'), _client('b')]),
    ]);
    final cubit = ClientsCubit(repo);
    await cubit.load();
    await cubit.loadMore();
    expect(cubit.state.clients.map((c) => c.id), ['a', 'b']);
    await cubit.close();
  });
}
