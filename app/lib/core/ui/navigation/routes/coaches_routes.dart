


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
    // His page lists the tiers by name; the tier he taps is the one the
    // membership detail opens on.
    void openMemberships(Coach coach, String? planId) => Navigator.of(context).pushNamed(
          membershipDetail,
          arguments: MembershipDetailArgs(
            coachId: coach.id,
            coachName: coach.displayName,
            planId: planId,
          ),
        );
    if (args is CoachProfileArgs) {
      return CoachProfileScreen(
        coach: args.coach,
        name: args.name,
        photoAsset: args.photoAsset,
        loadPlans: ServiceLocator.loadCoachPlans,
        onOpenMemberships: openMemberships,
      );
    }
    return CoachProfileScreen(
      coach: args is Coach ? args : null,
      loadPlans: ServiceLocator.loadCoachPlans,
      onOpenMemberships: openMemberships,
    );
  },
};
