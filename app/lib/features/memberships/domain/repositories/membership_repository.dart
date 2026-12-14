import '../entities/membership_plan.dart';

/// What the client can subscribe to, and what he already has.
abstract interface class MembershipRepository {
  Future<MembershipOffers> load();
}
