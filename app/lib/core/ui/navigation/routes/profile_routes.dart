


// The profile routes.


import '../nav_support.dart';
import '../route_paths.dart';

Map<String, WidgetBuilder> get profileRoutes => {
  profile: profileMenuScreen,
  profileInfo: profileScreen,
  // The announcer wraps home so the live feed runs while he is anywhere
  // on the main screen: the badge moves and the phone gets a line, not
  // just the badge.
  // One shell, one bar, five siblings: the client's root tabs swap in
  // place and each keeps its own state.
  formCheck: (_) => FormCheckScreen(
        controller: FormCheckSendController(
          upload: ServiceLocator.uploadFormCheckClip,
          save: ServiceLocator.saveFormCheckClip,
        ),
      ),
  // The coaches list is the first screen after signing in, so it lives in
  // the shell with the bar under it like any other first tab.
  credits: (_) => CreditsScreen(load: ServiceLocator.loadAttributions),
  screenIndex: (_) => const ScreenIndexScreen(),
};
