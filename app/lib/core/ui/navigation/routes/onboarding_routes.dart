// The onboarding routes.

import '../nav_support.dart';
import '../route_paths.dart';

Map<String, WidgetBuilder> get onboardingRoutes => {
      splash: (_) => SplashScreen(gate: ServiceLocator.sessionGate),
      onboarding: (_) => const OnboardingScreen(),
      questionnaire: (context) {
        final t = AppLocalizations.of(context);
        final navigator = Navigator.of(context);
        final draft = ServiceLocator.registrationDraft..restore();
        final goals = GoalProfileController(initial: draft.answers);
        final auth = authController();
        final registration = RegistrationController(
          auth: auth,
          draft: draft,
          saveAnswers: ServiceLocator.saveGoalAnswers,
        );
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
                        unawaited(navigator.pushNamedAndRemoveUntil(
                            coaches, (_) => false));
                      }()),
                    ),
                  ),
                );
                return t.confirmYourEmail;
              case RegistrationResult.failed:
                // Once the account exists the only thing left is the answer
                // save, and pressing again retries just that.
                if (auth.user != null) return t.accountCreatedAnswersPending;
                return signUpReason(registration.failureReason, t);
            }
          },
          onEditCredentials: () =>
              unawaited(navigator.pushReplacementNamed(register)),
          onDone: () => unawaited(
              navigator.pushNamedAndRemoveUntil(coaches, (_) => false)),
        );
      },
      journeyIntro: (context) => EntryBarHost(
            entries: [
              NavEntry(
                  AppLocalizations.of(context).navContinueToQuestionnaire,
                  () => Navigator.of(context)
                      .pushReplacementNamed(questionnaire)),
            ],
            child: const JourneyIntroScreen(),
          ),
      registrationSuccess: (context) => EntryBarHost(
            entries: [
              NavEntry(
                  AppLocalizations.of(context).navFindACoach,
                  () => Navigator.of(context)
                      .pushNamedAndRemoveUntil(coaches, (_) => false)),
            ],
            child: const RegistrationSuccessScreen(),
          ),
    };
