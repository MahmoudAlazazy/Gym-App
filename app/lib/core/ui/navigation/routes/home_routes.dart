// The home routes.

import '../nav_support.dart';
import '../route_paths.dart';

Map<String, WidgetBuilder> get homeRoutes => {
      home: (context) {
        final bell = notificationsController()..load();
        final homeController = HomeController(ServiceLocator.loadHomeOverview);
        // Home is the first tab and the one that opens; until he has a coach
        // the coaches list sits beside it as its own tab.
        return AnimatedBuilder(
          animation: homeController,
          builder: (context, _) {
            return clientShell(
              context,
              bell: bell,
              home: clientHomeTab(context,
                  controller: homeController, bell: bell),
              coaches: CoachesScreen(
                  controller: CoachesController(ServiceLocator.loadCoaches)),
            );
          },
        );
      },
      notifications: (_) =>
          NotificationsScreen(controller: notificationsController()..load()),
    };
