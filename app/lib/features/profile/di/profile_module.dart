import 'package:get_it/get_it.dart';

import '../../../core/di/service_locator.dart';
import '../presentation/profile_cubit.dart';

/// The profile feature's own registrations.
///
/// The rest of the app still builds its use cases through the service locator;
/// the profile feature is moving onto the container one piece at a time, and
/// this is the piece that owns the cubit the page and the menu above it read.
void registerProfileModule(GetIt getIt) {
  if (getIt.isRegistered<ProfileCubit>()) getIt.unregister<ProfileCubit>();
  getIt.registerFactory<ProfileCubit>(
    () => ProfileCubit(
      loadCurrentUser: ServiceLocator.loadCurrentUser,
      loadOffers: ServiceLocator.loadMembershipOffers,
      avatarRepository: ServiceLocator.avatarRepository,
      updateProfile: ServiceLocator.updateProfile,
    ),
  );
}

/// The profile feature's one container.
final GetIt profileContainer = GetIt.instance;
