import 'package:get_it/get_it.dart';

import '../../../core/di/service_locator.dart';
import '../domain/usecases/chat_usecases.dart';
import '../presentation/chat_thread_cubit.dart';

/// The chat feature's own registrations.
///
/// The rest of the app still builds its use cases through the service locator;
/// the chat feature is moving onto the container one piece at a time, and this
/// is the piece that owns the cubit its screens read.
void registerChatModule(GetIt getIt) {
  _put<LoadConversation>(getIt, ServiceLocator.loadConversation);
  _put<LoadOlderMessages>(getIt, ServiceLocator.loadOlderMessages);
  _put<WatchConversation>(getIt, ServiceLocator.watchConversation);
  _put<SendChatMessage>(getIt, ServiceLocator.sendChatMessage);
  _put<SendChatAttachment>(getIt, ServiceLocator.sendChatAttachment);
  _put<DeleteChatMessage>(getIt, ServiceLocator.deleteChatMessage);
  _put<WatchPeerTyping>(getIt, ServiceLocator.watchPeerTyping);
  _put<SetChatTyping>(getIt, ServiceLocator.setChatTyping);

  if (getIt.isRegistered<ChatThreadCubit>()) {
    getIt.unregister<ChatThreadCubit>();
  }
  getIt.registerFactory<ChatThreadCubit>(
    () => ChatThreadCubit(
      load: _of<LoadConversation>(getIt),
      loadOlder: _of<LoadOlderMessages>(getIt),
      watch: _of<WatchConversation>(getIt),
      send: _of<SendChatMessage>(getIt),
      sendAttachment: _of<SendChatAttachment>(getIt),
      delete: _of<DeleteChatMessage>(getIt),
      watchTyping: _of<WatchPeerTyping>(getIt),
      setTyping: _of<SetChatTyping>(getIt),
    ),
  );
}

/// The chat feature's one container.
final GetIt chatContainer = GetIt.instance;

void _put<T extends Object>(GetIt getIt, T? value) {
  if (value == null) return;
  if (getIt.isRegistered<T>()) getIt.unregister<T>();
  getIt.registerSingleton<T>(value);
}

T? _of<T extends Object>(GetIt getIt) =>
    getIt.isRegistered<T>() ? getIt<T>() : null;
