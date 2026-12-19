// The home routes.

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../di/service_locator.dart';
import '../../../../features/home/presentation/home_cubit.dart';
import '../nav_support.dart';
import '../route_paths.dart';

Map<String, WidgetBuilder> get homeRoutes => {
      home: (context) {
        final bell = notificationsController()..load();
        final homeController = ServiceLocator.homeController;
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
              coaches: CoachesScreen(
                  controller: CoachesController(ServiceLocator.loadCoaches)),
            );
          },
        );
      },
      notifications: (_) =>
          NotificationsScreen(controller: notificationsController()..load()),
    };
