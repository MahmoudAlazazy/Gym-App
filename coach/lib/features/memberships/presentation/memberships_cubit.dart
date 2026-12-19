import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/memberships_repository.dart';
import '../domain/coach_plan.dart';
import '../domain/coach_subscription.dart';

/// The coach's memberships as the screens draw them.
class MembershipsState {
  const MembershipsState({
    this.plans = const [],
    this.subscriptions = const [],
    this.earnings = const CoachEarnings(),
    this.saved = false,
    this.busy = false,
    this.failure,
  });

  final List<CoachPlan> plans;
  final List<CoachSubscription> subscriptions;
  final CoachEarnings earnings;

  /// True after a save the server accepted, until the next edit.
  final bool saved;
  final bool busy;
  final Object? failure;
}

/// The memberships' state: the tiers he sells and the ones his clients hold.
class MembershipsCubit extends Cubit<MembershipsState> {
  MembershipsCubit(this._repo) : super(const MembershipsState());

  final MembershipsRepository _repo;

  List<CoachPlan> get plans => state.plans;

  /// The ones still on sale, in the order the coach put them in.
  List<CoachPlan> get offered => state.plans.where((p) => p.isActive).toList();

  List<CoachSubscription> get subscriptions => state.subscriptions;
  CoachEarnings get earnings => state.earnings;
  bool get saved => state.saved;
  bool get busy => state.busy;
  Object? get failure => state.failure;
  bool get hasFailed => state.failure != null;

  MembershipsState _copy({
    List<CoachPlan>? plans,
    List<CoachSubscription>? subscriptions,
    CoachEarnings? earnings,
    bool? saved,
    bool busy = false,
    Object? failure,
  }) =>
      MembershipsState(
        plans: plans ?? state.plans,
        subscriptions: subscriptions ?? state.subscriptions,
        earnings: earnings ?? state.earnings,
        saved: saved ?? false,
        busy: busy,
        failure: failure,
      );

  Future<void> loadPlans() async {
    if (state.busy) return;
    emit(_copy(busy: true));
    try {
      emit(_copy(plans: await _repo.plans()));
    } catch (error) {
      emit(_copy(failure: error));
    }
  }

  Future<void> loadMemberships() async {
    if (state.busy) return;
    emit(_copy(busy: true));
    try {
      final subscriptions = await _repo.subscriptions();
      final earnings = await _repo.earnings();
      emit(_copy(subscriptions: subscriptions, earnings: earnings));
    } catch (error) {
      emit(_copy(failure: error));
    }
  }

  Future<bool> save(CoachPlanDraft draft) async {
    if (state.busy) return false;
    emit(_copy(busy: true));
    try {
      await _repo.savePlan(draft);
      emit(_copy(plans: await _repo.plans(), saved: true));
      return true;
    } catch (error) {
      emit(_copy(failure: error));
      return false;
    }
  }

  Future<bool> retire(String id) async {
    if (state.busy) return false;
    emit(_copy(busy: true));
    try {
      await _repo.retirePlan(id);
      emit(_copy(plans: await _repo.plans()));
      return true;
    } catch (error) {
      emit(_copy(failure: error));
      return false;
    }
  }

  /// A new edit clears the saved line, so it never sits under a value that has
  /// changed since.
  void clearSaved() {
    if (!state.saved) return;
    emit(_copy());
  }
}
