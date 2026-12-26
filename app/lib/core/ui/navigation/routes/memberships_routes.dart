// The memberships routes.

import '../nav_support.dart';
import '../../../../features/memberships/presentation/screens/client_plans_screen.dart';

import 'package:go_router/go_router.dart';
import '../route_paths.dart';

Map<String, WidgetBuilder> get membershipsRoutes => {
      // The plans a client with no coach can buy, and the trial that comes
      // before them. The card is the coach profile's own, not a copy.
      clientPlans: (context) {
        final source = ServiceLocator.clientPlanSource;
        if (source == null) return const RouteErrorScreen(route: clientPlans);
        return ClientPlansScreen(source: source);
      },
      // One coach's tiers, the receipt and the request. It replaces the old
      // memberships list and the separate confirmation screen: the client reads
      // what he can buy where he picks it, and the waiting state stays on the page
      // he sent from.
      membershipDetail: (context) {
        final args = RouteArgs.require<MembershipDetailArgs>(
            ModalRoute.of(context)?.settings.arguments);
        if (args == null)
          return const RouteErrorScreen(route: membershipDetail);
        final upload = ServiceLocator.uploadMembershipReceipt;
        final submit = ServiceLocator.submitMembershipRequest;
        return MembershipDetailScreen(
          coachId: args.coachId,
          coachName: args.coachName,
          initialPlanId: args.planId,
          loadPlans: ServiceLocator.loadCoachPlans,
          // His photo, his specialty and his rating above his tiers: the same coach
          // read the directory already does, not a new screen.
          loadCoach: ServiceLocator.loadCoach,
          // So a request that is still pending opens this page in its sent state.
          loadOffers: ServiceLocator.loadMembershipOffers,
          demo: upload == null || submit == null,
          onUploadReceipt: upload == null
              ? null
              : (picked) =>
                  upload(bytes: picked.bytes, extension: picked.extension),
          onSubmit: submit == null
              ? null
              : (plan, path) => submit(plan: plan, receiptPath: path),
          loadPaymentDestinations: ServiceLocator.loadPaymentDestinations,
          onSaved: submit == null
              ? null
              : ServiceLocator.notificationPresenter.ensurePermission,
        );
      },
      // This app makes clients: a coach registers in the coach app, so there
      // is no fork to ask about and no coach destination to send him to.
      checkout: (context) {
        final args = RouteArgs.require<CheckoutArgs>(
            ModalRoute.of(context)?.settings.arguments);
        if (args == null) return const RouteErrorScreen(route: checkout);
        return CheckoutScreen(
          plan: args.plan,
          coachName: args.coachName,
          // The real payment path this app has today: a transfer, its receipt
          // uploaded, and the request sent for the coach to approve.
          onPayByReceipt: () => context.push(membershipDetail, extra: MembershipDetailArgs(
              coachId: args.coachId ?? '',
              coachName: args.coachName,
              planId: args.plan.id,
            ),
          ),
        );
      },
    };
