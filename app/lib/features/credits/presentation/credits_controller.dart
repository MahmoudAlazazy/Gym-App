import '../../../core/state/controller.dart';
import '../domain/entities/exercise_attribution.dart';
import '../domain/usecases/load_attributions.dart';

/// The credits screen's list.
class CreditsController extends Controller {
  CreditsController(this._load);

  final LoadAttributions? _load;

  List<ExerciseAttribution> _attributions = const [];

  List<ExerciseAttribution> get attributions => _attributions;
  bool get isDemo => _load == null;

  Future<void> load() async {
    final useCase = _load;
    if (useCase == null) return;
    await run(() async {
      _attributions = await useCase();
    });
  }
}
