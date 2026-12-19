import 'package:get_it/get_it.dart';

import '../data/clients_repository.dart';
import '../presentation/clients_cubit.dart';

/// The clients feature's own registrations.
void registerClientsModule(GetIt getIt, {required ClientsRepository repository}) {
  if (getIt.isRegistered<ClientsCubit>()) getIt.unregister<ClientsCubit>();
  getIt.registerFactory<ClientsCubit>(() => ClientsCubit(repository));
}

final GetIt clientsContainer = GetIt.instance;
