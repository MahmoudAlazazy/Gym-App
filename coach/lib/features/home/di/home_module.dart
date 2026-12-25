import 'package:get_it/get_it.dart';

import '../../clients/data/clients_repository.dart';
import '../../meals/data/meals_repository.dart';
import '../../sessions/data/assignments_repository.dart';
import '../data/api_home_source.dart';
import '../presentation/home_cubit.dart';

/// The dashboard's own registrations.
///
/// The numbers come from the API when it answers and from the repositories when
/// it does not, so both are handed in here and the cubit decides. One dashboard
/// per shell: a tab that is left and come back to re-reads the same holder.
void registerHomeModule(
  GetIt getIt, {
  required ClientsRepository clients,
  required AssignmentsRepository assignments,
  required MealsRepository meals,
  ApiHomeSource? apiHome,
  DateTime Function()? clock,
}) {
  if (getIt.isRegistered<HomeCubit>()) getIt.unregister<HomeCubit>();
  getIt.registerFactory<HomeCubit>(
    () => HomeCubit(
      clients: clients,
      assignments: assignments,
      meals: meals,
      apiHome: apiHome,
      clock: clock,
    ),
  );
}

/// The dashboard's container, the same one the rest of the app uses.
/// The home feature's own container: its own instance, not the global one.
final GetIt homeContainer = GetIt.asNewInstance();
