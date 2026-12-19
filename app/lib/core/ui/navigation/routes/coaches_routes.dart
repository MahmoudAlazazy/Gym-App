// The coaches routes.

import '../nav_support.dart';

import 'package:go_router/go_router.dart';
import '../route_paths.dart';
import '../../../../features/home/di/home_module.dart';

Map<String, WidgetBuilder> get coachesRoutes => {
      coaches: (context) {
        final bell = notificationsController()..load();
        return clientShell(
          context,
          bell: bell,
          // Opened from the profile menu, so the coaches list is the tab he is
          // on, with Home still in the bar beside it.
          initialIndex: 1,
          home: clientHomeTab(context,
              controller: homeContainer<HomeCubit>(),
              bell: bell),
          coaches: CoachesScreen(
            controller: CoachesController(ServiceLocator.loadCoaches),
          ),
        );
      },
      // The card passes the coach it was built from, so his page shows him
      // and not the reference coach.
      coachProfile: (context) {
        final args = ModalRoute.of(context)?.settings.arguments;
        // He picks a tier on the profile; Continue takes him to the receipt step
        // for that tier, which is where the request is sent.
        void continueWith(Coach coach, MembershipPlan plan) =>
            context.push(checkout, extra: CheckoutArgs(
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
