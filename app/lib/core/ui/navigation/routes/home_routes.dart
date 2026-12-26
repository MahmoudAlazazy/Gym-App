import 'package:flutter_bloc/flutter_bloc.dart';

// The home routes.

import '../nav_support.dart';
import '../route_paths.dart';

Map<String, WidgetBuilder> get homeRoutes => {
      home: (context) {
        final bell = notificationsController()..load();
        final homeController = HomeCubit(ServiceLocator.loadHomeOverview);
        // One directory controller for the life of this route. Built inside the
        // BlocBuilder below it was a new cubit on every home emission while the
        // screen's State was reused, so the tab read a cubit that had never
        // loaded and drew an empty directory with no error and no spinner.
        final coachesController = CoachesCubit(ServiceLocator.loadCoaches);
        // Home is the first tab and the one that opens; until he has a coach
        // the coaches list sits beside it as its own tab.
        return BlocBuilder<HomeCubit, HomeState>(
          bloc: homeController,
          builder: (context, _) {
            return clientShell(
              context,
              bell: bell,
              home: clientHomeTab(context,
                  controller: homeController, bell: bell),
              coaches: CoachesScreen(controller: coachesController),
            );
          },
        );
      },
      notifications: (_) =>
          NotificationsScreen(controller: notificationsController()..load()),
    };
