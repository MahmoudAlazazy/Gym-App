// The auth routes.

import '../nav_support.dart';
import '../route_paths.dart';

Map<String, WidgetBuilder> get authRoutes => {
      auth: (context) {
        final draft = ServiceLocator.registrationDraft..restore();
        return AuthScreen(
          controller: authController(),
          onSignedUp: (fullName, email, password) {
            draft.keep(fullName: fullName, email: email, password: password);
            unawaited(
                Navigator.of(context).pushReplacementNamed(questionnaire));
          },
          onSignedIn: () => unawaited(afterSignIn(context)),
        );
      },
      signIn: (context) => SignInScreen(
            controller: authController(),
            // The gate decides, so signing in here lands where a reopened app
            // would: the coach list for a client with answers on file.
            onSignedIn: () => unawaited(afterSignIn(context)),
            // A new person picks client or coach first, then lands on the
            // register form with that choice; the fork is not lost.
            onRegister: () =>
                unawaited(Navigator.of(context).pushReplacementNamed(register)),
          ),
      // The form creates nothing. What he typed waits in the draft while the
      // questionnaire runs, and the account is made on the last step.
      register: (context) {
        final draft = ServiceLocator.registrationDraft..restore();
        return RegisterScreen(
          controller: authController(),
          initialName: draft.fullName.isEmpty ? null : draft.fullName,
          initialEmail: draft.email.isEmpty ? null : draft.email,
          onContinue: (fullName, email, password) {
            draft.keep(fullName: fullName, email: email, password: password);
            unawaited(
                Navigator.of(context).pushReplacementNamed(questionnaire));
          },
          onGoToSignIn: () =>
              unawaited(Navigator.of(context).pushReplacementNamed(signIn)),
        );
      },
      resetPassword: (context) => ResetPasswordScreen(
            controller: authController(),
            onSignedIn: () => unawaited(afterSignIn(context)),
          ),
      verifyEmail: (context) => VerifyEmailScreen(
            controller: authController(),
            onVerified: () => Navigator.of(context)
                .pushNamedAndRemoveUntil(coaches, (_) => false),
          ),
    };
