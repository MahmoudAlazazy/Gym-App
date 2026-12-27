import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/error/app_exception.dart';
import 'package:gym_app/core/network/secure_token_store.dart';
import 'package:gym_app/core/session/session_decision_store.dart';
import 'package:gym_app/core/session/session_gate.dart';
import 'package:gym_app/core/session/session_unreachable_screen.dart';
import 'package:gym_app/core/ui/navigation/app_router.dart';
import 'package:gym_app/core/ui/theme/app_theme.dart';
import 'package:gym_app/features/auth/domain/entities/app_user.dart';
import 'package:gym_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:gym_app/features/auth/domain/usecases/auth_usecases.dart';
import 'package:gym_app/features/onboarding/domain/entities/goal_profile.dart';
import 'package:gym_app/features/onboarding/domain/repositories/goal_profile_repository.dart';
import 'package:gym_app/features/onboarding/domain/usecases/goal_usecases.dart';
import 'package:gym_app/features/onboarding/presentation/screens/splash_screen.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

/// The first screen, when the things under it do not answer.
///
/// Three ways the app could sit on the splash for good, each pinned here:
/// a session the server has already ended (that is a signed-out device, not an
/// error), a gate that throws, and a keystore write that never returns. None of
/// them may cost the person the app.

/// A repository whose session read fails the way an expired, unrenewable token
/// fails.
class _ExpiredSession implements AuthRepository {
  @override
  Future<AppUser?> currentUser() async =>
      throw const AppException('Your session ended. Sign in again.',
          code: 'session_expired');

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// A session read that answers, so the gate moves on to the questionnaire.
class _SignedIn implements AuthRepository {
  @override
  Future<AppUser?> currentUser() async =>
      const AppUser(id: 'u1', role: UserRole.client, fullName: 'أحمد');

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// A questionnaire read that never answers: the second request on the boot
/// path, and the one that used to have no budget of its own.
class _SilentQuestionnaire implements GoalProfileRepository {
  @override
  Future<GoalProfile?> load() => Completer<GoalProfile?>().future;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// A gate that fails rather than answering.
class _ThrowingGate implements SessionGate {
  const _ThrowingGate();

  @override
  Future<SessionDecision> decide() async =>
      throw StateError('the session read threw');

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// A keystore that accepts the call and never answers it.
class _WedgedStorage extends FlutterSecureStorage {
  const _WedgedStorage();

  @override
  Future<String?> read({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) =>
      Completer<String?>().future;

  @override
  Future<void> write({
    required String key,
    required String? value,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) =>
      Completer<void>().future;
}

void main() {
  test('an ended session opens the walkthrough, not an error screen', () async {
    final gate = SessionGate(loadCurrentUser: LoadCurrentUser(_ExpiredSession()));
    final decision = await gate.decide();
    expect(decision.destination, SessionDestination.onboarding);
  });

  test('a questionnaire read that never answers still opens the app', () async {
    final gate = SessionGate(
      loadCurrentUser: LoadCurrentUser(_SignedIn()),
      loadGoalProfile: LoadGoalProfile(_SilentQuestionnaire()),
      // The real budget is forty-five seconds; the behaviour is the same at any
      // length, and a test may not wait that long.
      bootBudget: const Duration(milliseconds: 50),
    );
    final started = DateTime.now();
    final decision = await gate.decide();
    final waited = DateTime.now().difference(started);

    // The account is known and signed in, so the app opens and the
    // questionnaire is one screen away - never the retry screen, and never a
    // splash held for the client's three sixty-second attempts.
    expect(decision.destination, SessionDestination.clientStart);
    expect(waited, lessThan(const Duration(seconds: 2)));
  });

  test('a keystore that never answers does not hold the sign-in', () async {
    final store = SecureTokenStore(storage: const _WedgedStorage());
    final started = DateTime.now();
    await store.save(accessToken: 'access-1', refreshToken: 'refresh-1');
    final waited = DateTime.now().difference(started);

    // It gives up inside its own budget instead of waiting for ever...
    expect(waited, lessThan(SecureTokenStore.writeBudget * 2));
    // ...and this launch is signed in anyway, because the pair is in hand.
    expect(await store.readAccessToken(), 'access-1');
    expect(await store.readRefreshToken(), 'refresh-1');
  });

  testWidgets('a gate that throws leaves the splash for the retry screen',
      (tester) async {
    tester.view.physicalSize = const Size(720, 1600);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp.router(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      locale: const Locale('ar'),
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      routerConfig: createAppRouter(
        decisions: SessionDecisionStore(),
        gate: const _ThrowingGate(),
      ),
    ));

    // The splash decodes real artwork: let the async work happen, then carry
    // the clock past the hold.
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await tester.pump();
    await tester.pump(
        SplashScreen.minimumHold + const Duration(milliseconds: 100));
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await tester.pumpAndSettle();

    expect(find.byType(SessionUnreachableScreen), findsOneWidget);
    expect(find.byType(SplashScreen), findsNothing);
    expect(find.text(AppLocalizations.of(
            tester.element(find.byType(SessionUnreachableScreen)))
        .retry), findsOneWidget);
  });
}
