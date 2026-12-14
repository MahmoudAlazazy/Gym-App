import '../../../core/state/controller.dart';
import '../domain/entities/coach_client.dart';
import '../domain/usecases/load_my_clients.dart';

/// The coach's client list.
class CoachClientsController extends Controller {
  CoachClientsController(this._load);

  final LoadMyClients? _load;

  List<CoachClient> _clients = const [];

  List<CoachClient> get clients => _clients;
  bool get isDemo => _load == null;

  Future<void> load() async {
    final useCase = _load;
    if (useCase == null) return;
    await run(() async {
      _clients = await useCase();
    });
  }
}
