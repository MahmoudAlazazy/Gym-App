// The support routes.

import '../nav_support.dart';
import '../route_paths.dart';

Map<String, WidgetBuilder> get supportRoutes => {
      missingSchema: (context) {
        final decision =
            ModalRoute.of(context)?.settings.arguments as SessionDecision?;
        return MissingSchemaScreen(
          file: decision?.missingFile ?? 'supabase/schema.sql',
          detail: decision?.detail,
        );
      },
    };
