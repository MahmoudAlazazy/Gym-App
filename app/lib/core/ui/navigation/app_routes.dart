import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../features/auth/presentation/screens/choose_account_type_screen.dart';
import '../../../features/coach_onboarding/presentation/coach_application_flow.dart';
import '../../../features/coaches/presentation/coaches_controller.dart';
import '../../../features/coaches/presentation/screens/coach_profile_screen.dart';
import '../../../features/coaches/presentation/screens/coaches_screen.dart';
import '../../../features/onboarding/presentation/screens/onboarding_screen.dart';
import '../../../features/onboarding/presentation/screens/splash_screen.dart';
import '../../di/service_locator.dart';

/// Route table. START_SCREEN lets a build open straight on one screen,
/// which is how each screen is screenshotted for design review.
abstract final class AppRoutes {
  static const String splash = '/';
  static const String onboarding = '/onboarding';
  static const String chooseAccountType = '/account-type';
  static const String coaches = '/coaches';
  static const String coachProfile = '/coach-profile';
  static const String becomeCoach = '/become-a-coach';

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
    return switch (requested) {
      'onboarding' => onboarding,
      'account-type' => chooseAccountType,
      'coaches' => coaches,
      'coach-profile' => coachProfile,
      'become-a-coach' => becomeCoach,
      _ => splash,
    };
  }

  static Map<String, WidgetBuilder> get map => {
        splash: (_) => const SplashScreen(),
        onboarding: (_) => const OnboardingScreen(),
        chooseAccountType: (_) => const ChooseAccountTypeScreen(),
        coaches: (_) => CoachesScreen(
              controller: CoachesController(ServiceLocator.loadCoaches),
            ),
        coachProfile: (_) => const CoachProfileScreen(),
        becomeCoach: (_) => CoachApplicationFlow(
              submitApplication: ServiceLocator.submitCoachApplication,
              uploadDocument: ServiceLocator.uploadCoachDocument,
            ),
      };
}
