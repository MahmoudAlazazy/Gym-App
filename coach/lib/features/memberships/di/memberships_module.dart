import 'package:get_it/get_it.dart';

import '../data/memberships_repository.dart';
import '../presentation/memberships_cubit.dart';

/// The memberships feature's own registrations.
///
/// A build on the demo backend has no memberships repository (there is no money
/// to read), so nothing is registered and the screens keep their "needs the
/// server" state. They ask [membershipsCubitOrNull] instead of reaching into the
/// scope for the repository themselves.
void registerMembershipsModule(GetIt getIt, {MembershipsRepository? repository}) {
  if (getIt.isRegistered<MembershipsCubit>()) getIt.unregister<MembershipsCubit>();
  if (repository == null) return;
  getIt.registerFactory<MembershipsCubit>(() => MembershipsCubit(repository));
}

/// The memberships cubit when this build has a repository, null when it does not.
MembershipsCubit? membershipsCubitOrNull() => membershipsContainer.isRegistered<MembershipsCubit>()
    ? membershipsContainer<MembershipsCubit>()
    : null;

/// The memberships feature's own container: its own instance, not the global one.
final GetIt membershipsContainer = GetIt.asNewInstance();
