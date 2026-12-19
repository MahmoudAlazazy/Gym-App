import '../../../core/state/controller.dart';
import '../data/clients_repository.dart';
import '../domain/client_detail.dart';
import '../domain/coach_client.dart';
import '../domain/nutrition_targets.dart';

/// The coach's client list, with the search field's filter kept here so the
/// screen stays a view.
class ClientsController extends Controller {
  ClientsController(this._repo);

  final ClientsRepository _repo;

  List<CoachClient> _clients = const [];
  String _query = '';

  List<CoachClient> get clients => _clients;
  String get query => _query;

  List<CoachClient> get filtered {
    final trimmed = _query.trim().toLowerCase();
    if (trimmed.isEmpty) return _clients;
    return [
      for (final client in _clients)
        if (client.name.toLowerCase().contains(trimmed) ||
            (client.planName ?? '').toLowerCase().contains(trimmed) ||
            (client.programTitle ?? '').toLowerCase().contains(trimmed))
          client,
    ];
  }

  int get unreadTotal => _clients.fold(0, (sum, c) => sum + c.unreadMessages);

  void search(String value) {
    if (value == _query) return;
    _query = value;
    notifyListeners();
  }

  Future<void> load() async {
    await run(() async {
      _clients = await _repo.loadClients();
    });
  }
}

/// One client's screen: his answers, his program, his sessions and his meals.
class ClientDetailController extends Controller {
  ClientDetailController(this._repo, this.clientId);

  final ClientsRepository _repo;
  final String clientId;

  ClientDetail? _detail;
  ClientDetail? get detail => _detail;

  Future<void> load() async {
    await run(() async {
      _detail = await _repo.loadDetail(clientId);
    });
  }

  /// Approves the numbers the coach confirmed, then reads the page again so the
  /// card shows the target the client is on instead of the suggestion.
  /// Takes the picture off a check-in, then reads the page again so the card
  /// stops showing it. The entry and its numbers stay.
  Future<bool> removeMealPhoto(String mealId) async {
    return run(() async {
      await _repo.removeMealPhoto(clientId, mealId);
      _detail = await _repo.loadDetail(clientId);
    });
  }

  Future<bool> approveTargets(TargetNumbers numbers) async {
    return run(() async {
      await _repo.approveTargets(clientId, numbers);
      _detail = await _repo.loadDetail(clientId);
    });
  }
}
