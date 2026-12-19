// The onboarding routes.

import '../nav_support.dart';

import 'package:go_router/go_router.dart';
import '../route_paths.dart';

Map<String, WidgetBuilder> get onboardingRoutes => {
      splash: (_) => SplashScreen(gate: ServiceLocator.sessionGate),
      onboarding: (_) => const OnboardingScreen(),
      // A Builder, because the navigator lives below the router: the screen's
      // own context is the first one that can push a page.
      questionnaire: (context) => Builder(builder: (context) {
        final t = AppLocalizations.of(context);
        final navigator = Navigator.of(context);
        // The draft was read back once before the first frame; the routes read
        // it from memory instead of asking the store again, so a restore can
        // never overwrite what he just typed.
        final draft = ServiceLocator.registrationDraft;
        final goals = GoalProfileController(initial: draft.answers);
        final auth = authCubit();
        final registration = registrationCubit();
        return QuestionnaireFlow(
          controller: goals,
          onFinish: () async {
            final result = await registration.submit(goals.answers);
            switch (result) {
              case RegistrationResult.created:
                return null;
              case RegistrationResult.needsConfirmation:
                // The server wants the address confirmed: the account is not
                // usable until the code is in, so the answers wait in the
                // draft and go up right after verification.
                await navigator.push(
                  MaterialPageRoute<void>(
                    builder: (_) => VerifyEmailScreen(
                      controller: auth,
                      onVerified: () => unawaited(() async {
                        await registration.submit(goals.answers);
                        if (context.mounted) await afterSignIn(context);
                      }()),
                    ),
                  ),
                );
                return t.confirmYourEmail;
              case RegistrationResult.failed:
                // Once the account exists the only thing left is the answer
                // save, and pressing again retries just that.
                if (auth.state.user != null) {
                  return t.accountCreatedAnswersPending;
                }
                return signUpReason(registration.failureReason, t);
            }
          },
          onEditCredentials: () => navigator.pushReplacementNamed(register),
          onDone: () => unawaited(afterSignIn(context)),
        );
      }),
      journeyIntro: (context) => EntryBarHost(
            entries: [
              NavEntry(
                  AppLocalizations.of(context).navContinueToQuestionnaire,
                  () => context.pushReplacement(questionnaire)),
            ],
            child: const JourneyIntroScreen(),
          ),
      registrationSuccess: (context) => EntryBarHost(
            entries: [
              NavEntry(
                  AppLocalizations.of(context).navFindACoach,
                  () => unawaited(afterSignIn(context))),
            ],
            child: const RegistrationSuccessScreen(),
          ),
    };
