@Tags(['live'])
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/network/api_client.dart';
import 'package:gym_app/core/network/token_store.dart';
import 'package:gym_app/core/session/session_gate.dart';
import 'package:gym_app/features/auth/data/datasources/auth_api_data_source.dart';
import 'package:gym_app/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:gym_app/features/auth/domain/usecases/auth_usecases.dart';

/// The session the app actually runs, against the deployed API.
///
/// Sign in, decide where the app opens, sign out, sign in again: the four steps
/// a person does, run through the same ApiClient, AuthApiDataSource and
/// SessionGate the app wires in ServiceLocator. Nothing here is a fake, so a
/// server that refuses the app's refresh shows up here.
///
/// It talks to a real server and needs the demo account, so it is tagged `live`
/// and skipped in the ordinary run:
///
///   flutter test --run-skipped --tags live test/session/live_session_test.dart
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  // flutter_test blocks real sockets by default; this test is the one that
  // wants them.
  HttpOverrides.global = null;

  const baseUrl = 'https://fitclub-api-9nnt.onrender.com';
  const email = 'demo.client1@fitclub-demo.test';
  const password = 'Demo!2026';

  late InMemoryTokenStore tokens;
  late ApiClient api;
  late AuthRepositoryImpl repository;
  late SessionGate gate;

  setUp(() {
    tokens = InMemoryTokenStore();
    api = ApiClient(
      tokenStore: tokens,
      baseUrl: baseUrl,
      timeout: const Duration(seconds: 60),
    );
    repository = AuthRepositoryImpl(AuthApiDataSource(api, tokens));
    gate = SessionGate(loadCurrentUser: LoadCurrentUser(repository));
  });

  tearDown(() => api.close());

  test('sign in, sign out and sign in again, end to end', () async {
    // 1. A fresh device: nobody is signed in, so the app opens the walkthrough.
    final fresh = await gate.decide();
    expect(fresh.destination, SessionDestination.onboarding,
        reason: 'no stored token is not a session');

    // 2. Sign in, the way the sign-in screen does.
    final signedIn = await SignIn(repository)(email: email, password: password);
    final user = signedIn.fold((failure) => fail('sign-in failed: ${failure.message}'), (u) => u);
    expect(user.id, isNotEmpty);
    expect(await tokens.readAccessToken(), isNotNull);
    expect(await tokens.readRefreshToken(), isNotNull);

    // 3. The gate the app asks right after signing in: this is the account.
    final afterSignIn = await gate.decide();
    expect(afterSignIn.destination, SessionDestination.clientStart);

    // 4. Sign out: the server revokes the refresh token and the pair is gone.
    final signedOut = await SignOut(repository)();
    signedOut.fold((failure) => fail('sign-out failed: ${failure.message}'), (_) {});
    expect(await tokens.readAccessToken(), isNull);
    expect(await tokens.readRefreshToken(), isNull);

    final afterSignOut = await gate.decide();
    expect(afterSignOut.destination, SessionDestination.onboarding,
        reason: 'a signed-out device opens the walkthrough, not the splash or a loop');

    // 5. Sign in again on the same device: the case he reported.
    final again = await SignIn(repository)(email: email, password: password);
    again.fold((failure) => fail('second sign-in failed: ${failure.message}'), (u) => u);

    final afterSecond = await gate.decide();
    expect(afterSecond.destination, SessionDestination.clientStart,
        reason: 'the second sign-in leaves a usable session');
  }, timeout: const Timeout(Duration(minutes: 3)));
}
