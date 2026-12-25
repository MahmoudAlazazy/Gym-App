import 'package:get_it/get_it.dart';

import '../data/chat_repository.dart';
import '../presentation/chat_thread_cubit.dart';
import '../presentation/conversations_cubit.dart';

/// The chat feature's own registrations.
///
/// The rest of the app still reads its repositories from the scope it builds;
/// the chat feature is moving onto the container one piece at a time, and this
/// is the piece that owns the repository and the controllers built on it.
void registerChatModule(GetIt getIt, {required ChatRepository repository}) {
  if (getIt.isRegistered<ChatRepository>()) getIt.unregister<ChatRepository>();
  getIt.registerSingleton<ChatRepository>(repository);

  if (getIt.isRegistered<ConversationsCubit>()) {
    getIt.unregister<ConversationsCubit>();
  }
  getIt.registerFactory<ConversationsCubit>(
    () => ConversationsCubit(getIt<ChatRepository>()),
  );

  if (getIt.isRegistered<ChatThreadCubit>()) {
    getIt.unregister<ChatThreadCubit>();
  }
  getIt.registerFactoryParam<ChatThreadCubit, String, String>(
    (clientId, clientName) => ChatThreadCubit(
      getIt<ChatRepository>(),
      clientId: clientId,
      clientName: clientName,
    ),
  );
}

/// The chat feature's own container.
///
/// Its own instance, not [GetIt.instance]: a feature cannot read another
/// feature's registrations by accident.
final GetIt chatContainer = GetIt.asNewInstance();
