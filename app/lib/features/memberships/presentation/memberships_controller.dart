import '../../../core/state/controller.dart';
import '../domain/entities/membership_plan.dart';
import '../domain/usecases/load_membership_offers.dart';

/// The memberships screen's state.
class MembershipsController extends Controller {
  MembershipsController(this._load);

  final LoadMembershipOffers? _load;

  MembershipOffers? _offers;

  MembershipOffers? get offers => _offers;
  bool get isDemo => _load == null;

  Future<void> load() async {
    final useCase = _load;
    if (useCase == null) return;
    await run(() async {
      _offers = await useCase();
    });
  }
}
