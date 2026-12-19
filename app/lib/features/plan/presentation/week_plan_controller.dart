import '../../../core/state/controller.dart';
import '../domain/entities/week_plan.dart';
import '../domain/usecases/load_week_plan.dart';

/// The plan screen's state: the week, and which day is selected.
class WeekPlanController extends Controller {
  WeekPlanController(this._load, {DateTime Function()? clock})
      : _clock = clock ?? DateTime.now;

  final LoadWeekPlan? _load;
  final DateTime Function() _clock;

  WeekPlan? _plan;
  DateTime? _selectedDay;

  WeekPlan? get plan => _plan;
  bool get isDemo => _load == null;

  /// The selected day, defaulting to today.
  DateTime get selectedDay {
    final selected = _selectedDay;
    if (selected != null) return selected;
    final now = _clock();
    return DateTime(now.year, now.month, now.day);
  }

  void selectDay(DateTime day) {
    _selectedDay = DateTime(day.year, day.month, day.day);
    notifyListeners();
  }

  Future<void> load() async {
    final useCase = _load;
    if (useCase == null) return;
    await run(() async {
      _plan = await useCase(today: _clock());
    });
  }
}
