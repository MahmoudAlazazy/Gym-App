// The tabs routes.

import '../../../../core/di/container.dart';

import '../../../../features/chat/presentation/chat_host.dart';
import '../../../../features/chat/presentation/chat_thread_cubit.dart';
import '../nav_support.dart';
import '../route_paths.dart';

Map<String, WidgetBuilder> get tabsRoutes => {
      progress: (context) => StableController<ProgressCubit>(
            create: () => ProgressCubit(ServiceLocator.loadProgress),
            builder: (context, controller) =>
                ProgressScreen(controller: controller),
          ),
      // The header names the coach, from the same read the home screen makes.
      chat: (context) => ChatHost(
            loadOverview: ServiceLocator.loadHomeOverview,
            cubit: appContainer<ChatThreadCubit>(),
          ),
    };
