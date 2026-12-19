// The tabs routes.

import '../../../../features/chat/di/chat_module.dart';

import 'package:go_router/go_router.dart';
import '../../../../features/chat/presentation/chat_host.dart';
import '../../../../features/chat/presentation/chat_thread_cubit.dart';
import '../nav_support.dart';
import '../route_paths.dart';

Map<String, WidgetBuilder> get tabsRoutes => {
      progress: (_) => ProgressScreen(
          controller: ProgressController(ServiceLocator.loadProgress)),
      // The header names the coach, from the same read the home screen makes.
      chat: (context) => ChatHost(
            onCheckInMeal: () => context.push(mealCheckIn),
            loadOverview: ServiceLocator.loadHomeOverview,
            cubit: chatContainer<ChatThreadCubit>(),
          ),
    };
