import '../entities/membership_plan.dart';
import '../repositories/membership_repository.dart';

class LoadMembershipOffers {
  const LoadMembershipOffers(this._repository);

  final MembershipRepository _repository;

  Future<MembershipOffers> call() => _repository.load();
}
