


// The tabs routes.


import '../nav_support.dart';
import '../route_paths.dart';

Map<String, WidgetBuilder> get tabsRoutes => {
  progress: (_) => ProgressScreen(controller: ProgressController(ServiceLocator.loadProgress)),
  chat: (context) => ChatScreen(
        onCheckInMeal: () =>
            Navigator.of(context).pushNamed(mealCheckIn),
        controller: ChatController(
          load: ServiceLocator.loadConversation,
          send: ServiceLocator.sendChatMessage,
          watch: ServiceLocator.watchConversation,
          sendAttachment: ServiceLocator.sendChatAttachment,
          watchTyping: ServiceLocator.watchPeerTyping,
          setTyping: ServiceLocator.setChatTyping,
        ),
      ),
};
