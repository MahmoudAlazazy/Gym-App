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
        // He picks a tier on the profile; Continue takes him to the receipt step
        // for that tier, which is where the request is sent.
        void continueWith(Coach coach, MembershipPlan plan) =>
            Navigator.of(context).pushNamed(
              checkout,
              arguments: CheckoutArgs(
                plan: plan,
                coachName: coach.displayName,
                coachId: coach.id,
              ),
            );
        if (args is CoachProfileArgs) {
          return CoachProfileScreen(
            coach: args.coach,
            name: args.name,
            photoAsset: args.photoAsset,
            loadPlans: ServiceLocator.loadCoachPlans,
            loadOffers: ServiceLocator.loadMembershipOffers,
            onContinue: continueWith,
          );
        }
        return CoachProfileScreen(
          coach: args is Coach ? args : null,
          loadPlans: ServiceLocator.loadCoachPlans,
          loadOffers: ServiceLocator.loadMembershipOffers,
          onContinue: continueWith,
        );
      },
    };
