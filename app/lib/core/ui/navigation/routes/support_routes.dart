// The support routes.

import '../../../session/session_unexpected_screen.dart';
import '../../../session/session_unreachable_screen.dart';
import '../nav_support.dart';
import '../route_paths.dart';

Map<String, WidgetBuilder> get supportRoutes => {
      unreachable: (_) => const SessionUnreachableScreen(),
      unexpected: (_) => const SessionUnexpectedScreen(),
    };
