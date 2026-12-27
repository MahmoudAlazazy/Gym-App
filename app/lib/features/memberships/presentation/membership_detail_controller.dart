import 'package:flutter/foundation.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

import '../../../core/services/document_picker.dart';
import '../domain/entities/membership_plan.dart';
import '../../coaches/domain/entities/coach.dart';
import '../domain/usecases/load_coach_plans.dart';
import '../../coaches/domain/usecases/load_coaches.dart';
import '../domain/usecases/load_membership_offers.dart';

/// The membership page's state: the tiers, the one he picked, the coach above
/// them, the receipt he chose, whether a request is already waiting, and the
/// flags for a read or a submit that failed.
///
/// It was fourteen setState calls on the screen. The screen listens now.
class MembershipDetailController extends ChangeNotifier {
  MembershipDetailController({
    required List<MembershipPlan> plans,
    required Coach? coach,
    required this.initialPlanId,
    required this.coachId,
    required this.loadPlans,
    required this.loadOffers,
    required this.loadCoach,
    required this.picker,
    required this.onPickDocument,
    required this.demo,
    required this.onUploadReceipt,
    required this.onSubmit,
    required this.onSaved,
  })  : plans = plans,
        coach = coach,
        loaded = plans.isNotEmpty;

  final String? initialPlanId;
  final String? coachId;
  final LoadCoachPlans? loadPlans;
  final LoadMembershipOffers? loadOffers;
  final LoadCoach? loadCoach;
  final DocumentPicker picker;
  final Future<PickedDocument?> Function()? onPickDocument;
  final bool demo;
  final Future<String> Function(PickedDocument receipt)? onUploadReceipt;
  final Future<void> Function(MembershipPlan plan, String path)? onSubmit;
  final Future<void> Function()? onSaved;

  List<MembershipPlan> plans;
  Coach? coach;
  int selected = 0;

  /// Tiers handed in are already an answer; nothing is being read.
  bool loaded;
  bool failed = false;
  Object? failure;

  PickedDocument? picked;
  String? error;
  bool busy = false;
  bool sent = false;
  ActiveMembership? active;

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

  /// The first read: the tier, what he already has with this coach, the coach
  /// himself, then his tiers.
  void start() {
    _select(initialPlanId);
    _readPending();
    _readCoach();
    final read = loadPlans;
    final id = coachId;
    if (read == null || id == null) return;
    _read(read, id);
  }

  /// Picks the tier the client tapped, and the best-value tier when he came from
  /// the section heading rather than from one row.
  void _select(String? planId) {
    if (plans.isEmpty) return;
    if (planId != null) {
      final index = plans.indexWhere((p) => p.id == planId);
      if (index >= 0) {
        selected = index;
        return;
      }
    }
    var longest = 0;
    for (var i = 1; i < plans.length; i++) {
      if (plans[i].intervalMonths > plans[longest].intervalMonths) longest = i;
    }
    selected = longest;
  }

  void choose(int index) => _change(() => selected = index);

  void _readPending() {
    final read = loadOffers;
    final id = coachId;
    if (read == null || id == null) return;
    read().then((offers) {
      if (_disposed) return;
      final held = offers.active;
      if (held != null && held.coachId == id && held.id != null) {
        _change(() => active = held);
      }
      final pending = offers.pending;
      if (pending == null || pending.coachId != id) return;
      _change(() => sent = true);
    }).catchError((Object _) {
      // A read that fails says nothing about his request: the screen keeps the
      // state it opened in rather than claiming the request is gone.
    });
  }

  /// The coach above his tiers. A read that fails leaves the row with the name
  /// the caller passed, rather than an empty frame.
  void _readCoach() {
    final read = loadCoach;
    final id = coachId;
    if (read == null || id == null || coach != null) return;
    read(id).then((found) {
      if (_disposed || found == null) return;
      _change(() => coach = found);
    }).catchError((Object _) {
      // Nothing to say: the header keeps the name it was opened with.
    });
  }

  void _read(LoadCoachPlans read, String id) {
    read(id).then((found) {
      if (_disposed) return;
      _change(() {
        plans = found;
        loaded = true;
        _select(initialPlanId);
      });
    }).catchError((Object error) {
      if (_disposed) return;
      _change(() {
        plans = const [];
        loaded = true;
        failed = true;
        failure = error;
      });
    });
  }

  void retry() {
    final read = loadPlans;
    final id = coachId;
    if (read == null || id == null) return;
    _change(() {
      failed = false;
      loaded = false;
      failure = null;
    });
    _read(read, id);
  }

  MembershipPlan? get plan {
    if (plans.isEmpty || selected >= plans.length) return null;
    return plans[selected];
  }

  Future<void> pick() async {
    _change(() => error = null);
    try {
      final pickedUp = onPickDocument == null
          ? await picker.pick()
          : await onPickDocument!();
      if (_disposed || pickedUp == null) return;
      _change(() => picked = pickedUp);
    } catch (e) {
      if (_disposed) return;
      _change(() => error = e.toString());
    }
  }

  /// Sends the receipt for review. The receipt goes up first: a pending row that
  /// points at nothing would put an empty receipt in front of the coach.
  Future<void> submit(AppLocalizations t) async {
    final chosen = plan;
    final receipt = picked;
    if (chosen == null) return;
    if (receipt == null) {
      _change(() => error = t.receiptRequired);
      return;
    }
    _change(() {
      busy = true;
      error = null;
    });
    try {
      if (!demo) {
        final upload = onUploadReceipt;
        final send = onSubmit;
        if (upload == null || send == null) {
          throw StateError('this screen was built without a way to save');
        }
        final path = await upload(receipt);
        await send(chosen, path);
      }
      if (_disposed) return;
      _change(() {
        busy = false;
        sent = true;
      });
      await onSaved?.call();
    } catch (e) {
      if (_disposed) return;
      _change(() {
        busy = false;
        error = '${t.submitFailed} $e';
      });
    }
  }
}
