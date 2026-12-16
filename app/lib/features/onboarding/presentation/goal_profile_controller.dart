import '../../../core/state/controller.dart';
import '../domain/entities/goal_profile.dart';
import '../domain/usecases/goal_usecases.dart';

/// The questionnaire's state: what the person has answered so far, and the
/// save for each step.
class GoalProfileController extends Controller {
  GoalProfileController(
      {LoadGoalProfile? load, SaveGoalAnswers? save, GoalAnswers? initial})
      : _load = load,
        _save = save,
        _answers = initial ?? const GoalAnswers();

  final LoadGoalProfile? _load;
  final SaveGoalAnswers? _save;

  GoalAnswers _answers;
  DateTime? _completedAt;

  GoalAnswers get answers => _answers;
  DateTime? get completedAt => _completedAt;
  bool get isComplete => _completedAt != null;

  /// With no use cases nothing is written while the steps run. On the
  /// registration journey that is on purpose: the answers stay in memory until
  /// the last step creates the account, and then they are saved in one go. The
  /// steps still merge and still count as answered.
  bool get isDemo => _save == null;

  Future<void> restore() async {
    final useCase = _load;
    if (useCase == null) return;
    await run(() async {
      final profile = await useCase();
      if (profile == null) return;
      _answers = profile.answers;
      _completedAt = profile.completedAt;
    });
  }

  /// Saves one step. The answers are merged locally too, so the next step shows
  /// what the person picked even before the row comes back.
  Future<bool> saveStep(GoalAnswers step) async {
    final merged = _answers.merge(step);
    final useCase = _save;
    if (useCase == null) {
      _answers = merged;
      notifyListeners();
      return true;
    }
    final ok = await run(() async {
      final saved = await useCase(merged);
      _answers = saved.answers;
      _completedAt = saved.completedAt;
    });
    if (ok) return true;
    _answers = merged;
    return false;
  }
}
