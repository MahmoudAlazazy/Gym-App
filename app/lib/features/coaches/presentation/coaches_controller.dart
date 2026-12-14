import '../../../core/state/controller.dart';
import '../domain/entities/coach.dart';
import '../domain/usecases/load_coaches.dart';

/// The directory's state: what is loaded, the search box and the specialty
/// chip. It talks to [LoadCoaches] and nothing else.
class CoachesController extends Controller {
  CoachesController(this._load);

  final LoadCoaches? _load;

  List<Coach> _coaches = const [];
  String _query = '';
  String? _specialty;

  List<Coach> get coaches => _coaches;
  String get query => _query;
  String? get specialty => _specialty;

  /// With no use case there is no backend; the screen keeps its own list and
  /// says nothing was loaded.
  bool get isDemo => _load == null;

  Future<void> load() async {
    final useCase = _load;
    if (useCase == null) return;
    await run(() async {
      _coaches = await useCase(query: _query, specialty: _specialty);
    });
  }

  Future<void> search(String value) {
    _query = value;
    return load();
  }

  Future<void> filter(String? specialty) {
    _specialty = specialty;
    return load();
  }
}
