// The auth routes.

import '../nav_support.dart';

import 'package:go_router/go_router.dart';
import '../route_paths.dart';

Map<String, WidgetBuilder> get authRoutes => {
      auth: (context) {
        final draft = ServiceLocator.registrationDraft..restore();
        return AuthScreen(
          controller: authCubit(),
          onSignedUp: (fullName, email, password) {
            draft.keep(fullName: fullName, email: email, password: password);
            context.pushReplacement(questionnaire);
          },
          onSignedIn: () => unawaited(afterSignIn(context)),
        );
      },
      signIn: (context) => SignInScreen(
            controller: authCubit(),
            initialEmail: ServiceLocator.takeSignInEmail(),
            // The gate decides, so signing in here lands where a reopened app
            // would: the coach list for a client with answers on file.
            onSignedIn: () => unawaited(afterSignIn(context)),
            // A new person picks client or coach first, then lands on the
            // register form with that choice; the fork is not lost.
            onRegister: () =>
                context.pushReplacement(register),
          ),
      // The form creates nothing. What he typed waits in the draft while the
      // questionnaire runs, and the account is made on the last step.
      register: (context) {
        final draft = ServiceLocator.registrationDraft..restore();
        return RegisterScreen(
          controller: authCubit(),
          initialName: draft.fullName.isEmpty ? null : draft.fullName,
          initialEmail: draft.email.isEmpty ? null : draft.email,
          onContinue: (fullName, email, password) {
            draft.keep(fullName: fullName, email: email, password: password);
            context.pushReplacement(questionnaire);
          },
          onGoToSignIn: () =>
              context.pushReplacement(signIn),
        );
      },
      // The reset ends at the sign-in form with the address already filled in:
      // the person signs in with the password he just chose, so he sees it work.
      resetPassword: (context) => ResetPasswordScreen(
            controller: authCubit(),
            onFinished: (email) {
              ServiceLocator.prefillSignIn(email);
              context.pushReplacement(signIn);
            },
          ),
      verifyEmail: (context) => VerifyEmailScreen(
            controller: authCubit(),
            onVerified: () => context.go(coaches),
          ),
    };
