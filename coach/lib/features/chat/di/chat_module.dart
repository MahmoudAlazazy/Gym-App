import 'package:get_it/get_it.dart';

import '../data/chat_repository.dart';
import '../presentation/chat_controllers.dart';

/// The chat feature's own registrations.
///
/// The rest of the app still reads its repositories from the scope it builds;
/// the chat feature is moving onto the container one piece at a time, and this
/// is the piece that owns the repository and the controllers built on it.
void registerChatModule(GetIt getIt, {required ChatRepository repository}) {
  if (getIt.isRegistered<ChatRepository>()) getIt.unregister<ChatRepository>();
  getIt.registerSingleton<ChatRepository>(repository);

  if (getIt.isRegistered<ConversationsController>()) {
    getIt.unregister<ConversationsController>();
  }
  getIt.registerFactory<ConversationsController>(
    () => ConversationsController(getIt<ChatRepository>()),
  );

  if (getIt.isRegistered<ChatThreadController>()) {
    getIt.unregister<ChatThreadController>();
  }
  getIt.registerFactoryParam<ChatThreadController, String, String>(
    (clientId, clientName) => ChatThreadController(
      getIt<ChatRepository>(),
      clientId: clientId,
      clientName: clientName,
    ),
  );
}

/// The chat feature's one container.
final GetIt chatContainer = GetIt.instance;
