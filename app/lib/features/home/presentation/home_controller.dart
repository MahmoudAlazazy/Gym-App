import '../../../core/state/controller.dart';
import '../domain/entities/home_overview.dart';
import '../domain/usecases/load_home_overview.dart';

/// The home screen's state. With no use case it reports demo and the screen
/// keeps its own fixtures.
class HomeController extends Controller {
  HomeController(this._load, {DateTime Function()? clock})
      : _clock = clock ?? DateTime.now;

  final LoadHomeOverview? _load;
  final DateTime Function() _clock;

  HomeOverview? _overview;

  HomeOverview? get overview => _overview;
  bool get isDemo => _load == null;

  Future<void> load() async {
    final useCase = _load;
    if (useCase == null) return;
    await run(() async {
      _overview = await useCase(today: _clock());
    });
  }
}
