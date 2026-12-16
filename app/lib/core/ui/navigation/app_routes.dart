

// Route table, composed from one module per feature.
//
// Each module owns the routes for its feature and builds its own controllers,
// so this file holds the paths, the composition and the one factory, and
// nothing else. START_SCREEN lets a build open straight on one screen:
//   flutter run --dart-define=START_SCREEN=coaches

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../session/session_gate.dart';
import 'nav_support.dart' show routeForDecision;
import 'route_error_screen.dart';
import 'route_paths.dart' as paths;
import 'routes/auth_routes.dart';
import 'routes/catalogue_routes.dart';
import 'routes/coaches_routes.dart';
import 'routes/home_routes.dart';
import 'routes/meals_routes.dart';
import 'routes/memberships_routes.dart';
import 'routes/onboarding_routes.dart';
import 'routes/plan_routes.dart';
import 'routes/profile_routes.dart';
import 'routes/support_routes.dart';
import 'routes/tabs_routes.dart';
import 'routes/tools_routes.dart';
import 'routes/workouts_routes.dart';

abstract final class AppRoutes {
  static const String splash = paths.splash;
  static const String onboarding = paths.onboarding;
  static const String formCheck = paths.formCheck;
  static const String notifications = paths.notifications;
  static const String coaches = paths.coaches;
  static const String coachProfile = paths.coachProfile;
  static const String register = paths.register;
  static const String signIn = paths.signIn;
  static const String auth = paths.auth;
  static const String questionnaire = paths.questionnaire;
  static const String home = paths.home;
  static const String membershipDetail = paths.membershipDetail;
  static const String profile = paths.profile;
  static const String profileInfo = paths.profileInfo;
  static const String support = paths.support;
  static const String terms = paths.terms;
  static const String privacy = paths.privacy;
  static const String licenses = paths.licenses;
  static const String yourPlan = paths.yourPlan;
  static const String progress = paths.progress;
  static const String chat = paths.chat;
  static const String workoutDetail = paths.workoutDetail;
  static const String programme = paths.programme;
  static const String targets = paths.targets;
  static const String programWeek = paths.programWeek;
  static const String workoutBuilder = paths.workoutBuilder;
  static const String ownPlanBuilder = paths.ownPlanBuilder;
  static const String mealLog = paths.mealLog;
  static const String mealCheckIn = paths.mealCheckIn;
  static const String missingSchema = paths.missingSchema;
  static const String journeyIntro = paths.journeyIntro;
  static const String registrationSuccess = paths.registrationSuccess;
  static const String verifyEmail = paths.verifyEmail;
  static const String resetPassword = paths.resetPassword;
  static const String checkout = paths.checkout;
  static const String credits = paths.credits;
  static const String clientPlan = paths.clientPlan;
  static const String workoutHome = paths.workoutHome;
  static const String exerciseBrowse = paths.exerciseBrowse;
  static const String library = paths.library;
  static const String exerciseDetail = paths.exerciseDetail;
  static const String exercisePicker = paths.exercisePicker;
  static const String muscleMap = paths.muscleMap;
  static const String pushDay = paths.pushDay;
  static const String workoutPlan = paths.workoutPlan;
  static const String screenIndex = paths.screenIndex;

  static const String _start = String.fromEnvironment('START_SCREEN');

  /// On web a screen can also be opened by URL, which is how the design
  /// review screenshots are taken:  .../?screen=coaches
  static String? get _fromUrl {
    if (!kIsWeb) return null;
    final value = Uri.base.queryParameters['screen'];
    return (value == null || value.isEmpty) ? null : value;
  }

  static String get startRoute {
    final requested = _fromUrl ?? (_start.isEmpty ? null : _start);
    if (requested == null) return splash;
    // Any registered route can be opened by name or by path, so the design and
    // capture tooling reaches every screen and not a chosen few. An unknown
    // name falls back to the splash rather than to a blank route.
    final key = requested.startsWith('/') ? requested : '/$requested';
    return map.containsKey(key) ? key : splash;
  }

  /// The route each session decision opens on.
  static String routeFor(SessionDecision decision) => routeForDecision(decision);

  /// Every route in the app, one module at a time.
  static final Map<String, WidgetBuilder> map = {
    ...authRoutes,
    ...onboardingRoutes,
    ...coachesRoutes,
    ...membershipsRoutes,
    ...homeRoutes,
    ...workoutsRoutes,
    ...catalogueRoutes,
    ...planRoutes,
    ...mealsRoutes,
    ...profileRoutes,
    ...tabsRoutes,
    ...toolsRoutes,
    ...supportRoutes,
  };

  /// The one route factory. A name that is not in the table lands on the route
  /// error screen, and each builder validates its own typed argument, so a bad
  /// deep link says what happened instead of throwing in a widget's build.
  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    final builder = map[settings.name];
    if (builder == null) {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => RouteErrorScreen(route: settings.name ?? '(no route name)'),
      );
    }
    return MaterialPageRoute<void>(settings: settings, builder: builder);
  }
}
