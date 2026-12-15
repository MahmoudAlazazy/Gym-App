import '../../../core/state/controller.dart';
import '../data/memberships_repository.dart';
import '../domain/coach_plan.dart';
import '../domain/coach_subscription.dart';

/// The coach's memberships: the tiers he sells and the ones his clients hold.
class MembershipsController extends Controller {
  MembershipsController(this._repo);

  final MembershipsRepository _repo;

  List<CoachPlan> _plans = const [];
  List<CoachSubscription> _subscriptions = const [];
  CoachEarnings _earnings = const CoachEarnings();
  bool _saved = false;

  List<CoachPlan> get plans => _plans;

  /// The ones still on sale, in the order the coach put them in.
  List<CoachPlan> get offered => _plans.where((p) => p.isActive).toList();

  List<CoachSubscription> get subscriptions => _subscriptions;
  CoachEarnings get earnings => _earnings;
  bool get saved => _saved;

  Future<void> loadPlans() async {
    await run(() async {
      _plans = await _repo.plans();
    });
  }

  Future<void> loadMemberships() async {
    await run(() async {
      _subscriptions = await _repo.subscriptions();
      _earnings = await _repo.earnings();
    });
  }

  Future<bool> save(CoachPlanDraft draft) async {
    _saved = false;
    final ok = await run(() async {
      await _repo.savePlan(draft);
      _plans = await _repo.plans();
    });
    _saved = ok;
    notifyListeners();
    return ok;
  }

  Future<bool> retire(String id) async {
    final ok = await run(() async {
      await _repo.retirePlan(id);
      _plans = await _repo.plans();
    });
    return ok;
  }

  void clearSaved() {
    if (!_saved) return;
    _saved = false;
    notifyListeners();
  }
}
