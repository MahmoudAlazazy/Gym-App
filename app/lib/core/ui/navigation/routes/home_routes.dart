// The home routes.

import '../nav_support.dart';
import '../route_paths.dart';

Map<String, WidgetBuilder> get homeRoutes => {
      home: (context) {
        final l = AppLocalizations.of(context);
        final bell = notificationsController()..load();
        final homeController = HomeController(ServiceLocator.loadHomeOverview);
        // Until he has a coach the first tab is the coaches list itself, and
        // it says so; once he subscribes the same tab is Home again.
        return AnimatedBuilder(
          animation: homeController,
          builder: (context, _) {
            final noCoach = homeController.overview?.coach == null;
            return clientShell(
              context,
              bell: bell,
              firstLabel: noCoach ? l.allCoaches : l.navHome,
              firstIcon:
                  noCoach ? Icons.people_outline_rounded : Icons.home_rounded,
              first: noCoach
                  ? CoachesScreen(
                      controller: CoachesController(ServiceLocator.loadCoaches))
                  : EntryBarHost(
                      entries: [
                        NavEntry(AppLocalizations.of(context).navWorkoutHome,
                            () => Navigator.of(context).pushNamed(workoutHome)),
                      ],
                      child: HomeScreen(
                        controller: homeController,
                        notifications: bell,
                        showTabBar: false,
                        onNotifications: () =>
                            Navigator.of(context).pushNamed(notifications),
                        onMessageCoach: () =>
                            Navigator.of(context).pushNamed(chat),
                        onOpenToday: (assignmentId) async {
                          await Navigator.of(context).pushNamed(workoutDetail,
                              arguments: assignmentId);
                          // A finished session changes the ring and the streak.
                          await homeController.load();
                        },
                        onOpenCoaches: () async {
                          await Navigator.of(context).pushNamed(coaches);
                          await homeController.load();
                        },
                      ),
                    ),
            );
          },
        );
      },
      notifications: (_) =>
          NotificationsScreen(controller: notificationsController()..load()),
      // The library has its own tab in the bar now, so this page carries no entry
      // bar of its own.
      workoutHome: (context) => WorkoutHomeScreen(
            controller: HomeController(ServiceLocator.loadHomeOverview),
          ),
    };
