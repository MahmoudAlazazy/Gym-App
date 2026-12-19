// The tabs routes.

import '../../../../features/chat/presentation/chat_host.dart';
import '../nav_support.dart';
import '../route_paths.dart';

Map<String, WidgetBuilder> get tabsRoutes => {
      progress: (_) => ProgressScreen(
          controller: ProgressController(ServiceLocator.loadProgress)),
      // The header names the coach, from the same read the home screen makes.
      chat: (context) => ChatHost(
            onCheckInMeal: () => Navigator.of(context).pushNamed(mealCheckIn),
            loadOverview: ServiceLocator.loadHomeOverview,
            controller: ChatController(
              load: ServiceLocator.loadConversation,
              send: ServiceLocator.sendChatMessage,
              watch: ServiceLocator.watchConversation,
              sendAttachment: ServiceLocator.sendChatAttachment,
              delete: ServiceLocator.deleteChatMessage,
              watchTyping: ServiceLocator.watchPeerTyping,
              setTyping: ServiceLocator.setChatTyping,
            ),
          ),
    };
