import '../../../core/state/controller.dart';
import '../domain/entities/progress_summary.dart';
import '../domain/usecases/load_progress.dart';

class ProgressController extends Controller {
  ProgressController(this._load);

  final LoadProgress? _load;

  ProgressSummary? _summary;

  ProgressSummary? get summary => _summary;
  bool get isDemo => _load == null;

  Future<void> load() async {
    final useCase = _load;
    if (useCase == null) return;
    await run(() async {
      _summary = await useCase();
    });
  }
}
