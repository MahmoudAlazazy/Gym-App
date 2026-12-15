


// The coaches routes.


import '../nav_support.dart';
import '../route_paths.dart';

Map<String, WidgetBuilder> get coachesRoutes => {
  coaches: (context) => clientShell(
        context,
        bell: notificationsController()..load(),
        firstLabel: AppLocalizations.of(context).allCoaches,
        firstIcon: Icons.people_outline_rounded,
        first: CoachesScreen(
          controller: CoachesController(ServiceLocator.loadCoaches),
        ),
      ),
  // The card passes the coach it was built from, so his page shows him
  // and not the reference coach.
  coachProfile: (context) {
    final args = ModalRoute.of(context)?.settings.arguments;
    // The profile prices this coach, and the plan he picks is what the
    // checkout subscribes him to.
    void subscribe(MembershipPlan plan) => Navigator.of(context)
        .pushNamed(membershipCheckout, arguments: plan);
    if (args is CoachProfileArgs) {
      return CoachProfileScreen(
        coach: args.coach,
        name: args.name,
        photoAsset: args.photoAsset,
        loadPlans: ServiceLocator.loadCoachPlans,
        onSubscribe: subscribe,
      );
    }
    return CoachProfileScreen(
      coach: args is Coach ? args : null,
      loadPlans: ServiceLocator.loadCoachPlans,
      onSubscribe: subscribe,
    );
  },
};
