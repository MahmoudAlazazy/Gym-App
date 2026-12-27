import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../memberships/domain/entities/membership_plan.dart';
import '../../memberships/presentation/plan_selection.dart';
import '../../memberships/domain/usecases/load_coach_plans.dart';
import '../../memberships/domain/usecases/load_membership_offers.dart';

/// What the coach's page reads: his tiers, which one is marked, whether a
/// request is already waiting, the membership he holds, and whether the read
/// failed and why.
///
/// It was eight setState calls on the screen. The screen listens now.
class CoachProfileController extends ChangeNotifier {
  CoachProfileController({
    required this.loadPlans,
    required this.loadOffers,
    required this.coachId,
    this.capture = false,
    this.initialPlans,
    this.initialSelected,
    this.initialActive,
  }) {
    if (capture) {
      plans = initialPlans ?? const [];
      plansLoaded = plans.isNotEmpty;
      selected = initialSelected ?? longestPlanIndex(plans);
      active = initialActive;
      return;
    }
    unawaited(_readOffers());
    unawaited(_readPlans());
  }

  /// Reads the coach's own memberships. Null with no API: the section then keeps
  /// the reference cards.
  final LoadCoachPlans? loadPlans;

  /// Reads what he already has with this coach: a request waiting, a membership
  /// he holds.
  final LoadMembershipOffers? loadOffers;

  final String? coachId;

  /// True for the off-screen copy that becomes the shared picture.
  final bool capture;

  final List<MembershipPlan>? initialPlans;
  final int? initialSelected;
  final ActiveMembership? initialActive;

  List<MembershipPlan> plans = const [];

  /// The tier he is on. The longest interval is the coach's own best value, so
  /// that is the one a page opens on.
  int selected = 0;

  /// True when this coach already has a request from him waiting for review.
  bool awaitingReview = false;

  /// The membership he already holds with this coach, when he holds one.
  ActiveMembership? active;

  /// True once the coach's own tiers came back.
  bool plansLoaded = false;

  /// True when the read itself failed, so the section can offer a retry.
  bool plansFailed = false;

  /// What the read threw, so an ended session is not reported as a connection
  /// problem: the two need different words from the client.
  Object? plansError;

  bool _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  void _change(void Function() change) {
    change();
    if (!_disposed) notifyListeners();
  }

  void choose(int index) => _change(() => selected = index);

  Future<void> _readOffers() async {
    final offers = loadOffers;
    final id = coachId;
    if (offers == null || id == null) return;
    await offers().then((value) {
      if (_disposed) return;
      final held = value.active;
      _change(() {
        awaitingReview = value.pending?.coachId == id;
        active = held != null && held.coachId == id ? held : null;
      });
      _selectHeldTier();
    }).catchError((Object _) {
      // A read that fails says nothing about his request: leave the page as it
      // opened rather than claiming there is nothing waiting.
    });
  }

  Future<void> _readPlans() async {
    final read = loadPlans;
    final id = coachId;
    if (read == null || id == null) return;
    // A failure leaves the section empty and the button off rather than showing
    // a price he never set.
    await read(id).then((loaded) {
      if (_disposed) return;
      _change(() {
        plans = loaded;
        plansLoaded = true;
        selected = longestPlanIndex(loaded);
      });
      _selectHeldTier();
    }).catchError((Object error) {
      if (_disposed) return;
      _change(() {
        plans = const [];
        plansLoaded = true;
        plansFailed = true;
        plansError = error;
      });
    });
  }

  /// The tier he is on is the one the page marks, whether or not it is the
  /// longest: a membership he holds is not a suggestion.
  void _selectHeldTier() {
    final index = heldTierIndex(plans, active?.intervalMonths);
    if (index != null && index != selected) _change(() => selected = index);
  }

  /// Asks for the tiers again, after a failed read.
  void retry() {
    unawaited(refresh());
  }

  /// Reads the page again: the coach's tiers and the membership he holds with
  /// him. A pull from the top runs this, so the spinner lasts as long as the
  /// two reads and the page keeps what it was showing while they run.
  Future<void> refresh() async {
    _change(() {
      plansFailed = false;
      plansLoaded = false;
      plansError = null;
    });
    await Future.wait<void>([_readPlans(), _readOffers()]);
  }
}
