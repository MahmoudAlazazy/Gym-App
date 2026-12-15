


// The memberships routes.


import '../nav_support.dart';
import '../route_paths.dart';

Map<String, WidgetBuilder> get membershipsRoutes => {
  membershipCheckout: (context) {
    final plan = ModalRoute.of(context)?.settings.arguments as MembershipPlan?;
    final controller = MembershipsController(
      ServiceLocator.loadMembershipOffers,
      upload: ServiceLocator.uploadMembershipReceipt,
      submit: ServiceLocator.submitMembershipRequest,
    );
    return MembershipConfirmationScreen(
      plan: plan!,
      coachName: null,
      demo: controller.isDemo,
      onUploadReceipt: controller.isDemo ? null : controller.uploadReceipt,
      onSubmit: controller.isDemo ? null : (path) => controller.submitReceipt(plan, path),
      onSaved: controller.isDemo ? null : ServiceLocator.notificationPresenter.ensurePermission,
    );
  },
  // This app makes clients: a coach registers in the coach app, so there
  // is no fork to ask about and no coach destination to send him to.
  checkout: (context) {
    final args =
        RouteArgs.require<CheckoutArgs>(ModalRoute.of(context)?.settings.arguments);
    if (args == null) return const RouteErrorScreen(route: checkout);
    return CheckoutScreen(plan: args.plan, coachName: args.coachName);
  },
  memberships: (context) => MembershipsScreen(
        controller: MembershipsController(
          ServiceLocator.loadMembershipOffers,
          upload: ServiceLocator.uploadMembershipReceipt,
          submit: ServiceLocator.submitMembershipRequest,
        ),
        // The only real path to a plan change today: the conversation with
        // the coach who owns it. The API refuses a second open
        // subscription, so the button never pretends to switch tiers.
        onMessageCoach: () => Navigator.of(context).pushNamed(chat),
      ),
};
