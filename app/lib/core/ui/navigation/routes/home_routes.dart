// The home routes.

import '../nav_support.dart';
import '../route_paths.dart';

Map<String, WidgetBuilder> get homeRoutes => {
      // The shell owns its controllers, so a router rebuild does not hand the
      // tabs a controller that has never loaded.
      home: (context) => const ClientShellRoute(),
      notifications: (context) => StableController<NotificationsCubit>(
            create: () => notificationsController()..load(),
            builder: (context, controller) =>
                NotificationsScreen(controller: controller),
          ),
    };
