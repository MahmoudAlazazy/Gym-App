import '../../../core/state/controller.dart';
import '../domain/entities/goal_profile.dart';
import '../domain/usecases/goal_usecases.dart';

/// The questionnaire's state: what the person has answered so far, and the
/// save for each step.
class GoalProfileController extends Controller {
  GoalProfileController({LoadGoalProfile? load, SaveGoalAnswers? save})
      : _load = load,
        _save = save;

  final LoadGoalProfile? _load;
  final SaveGoalAnswers? _save;

  GoalAnswers _answers = const GoalAnswers();
  DateTime? _completedAt;

  GoalAnswers get answers => _answers;
  DateTime? get completedAt => _completedAt;
  bool get isComplete => _completedAt != null;

  /// With no use cases there is no backend; the screen keeps its own answers
  /// and says nothing was saved.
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
    final useCase = _save;
    if (useCase == null) return false;
    final merged = _answers.merge(step);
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
