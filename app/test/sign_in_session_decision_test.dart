import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_secure_storage_platform_interface/flutter_secure_storage_platform_interface.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/network/api_client.dart';
import 'package:gym_app/core/network/secure_token_store.dart';
import 'package:gym_app/core/network/token_store.dart';
import 'package:gym_app/core/ui/navigation/nav_support.dart' show routeForDecision;
import 'package:gym_app/core/session/session_gate.dart';
import 'package:gym_app/features/auth/data/datasources/auth_api_data_source.dart';
import 'package:gym_app/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:gym_app/features/auth/domain/usecases/auth_usecases.dart';
import 'package:gym_app/features/onboarding/data/datasources/api_goal_profile_data_source.dart';
import 'package:gym_app/features/onboarding/domain/usecases/goal_usecases.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// Where the gate sends a client who signs in, over the real data layer.
///
/// The payloads are the ones the live API answers with, so a change to a key
/// name or an envelope shape shows up here as the wrong destination rather than
/// as a person being walked back into the questionnaire after signing in.
/// The keystore as the bug met it on the phone: the write is accepted and the
/// next read in the same launch comes back empty, so the app has no user right
/// after a sign-in that worked.
class _ForgottenKeystore extends FlutterSecureStoragePlatform {
  @override
  Future<void> write(
      {required String key,
      required String value,
      required Map<String, String> options}) async {}

  @override
  Future<String?> read(
          {required String key, required Map<String, String> options}) async =>
      null;

  @override
  Future<bool> containsKey(
          {required String key, required Map<String, String> options}) async =>
      false;

  @override
  Future<void> delete(
      {required String key, required Map<String, String> options}) async {}

  @override
  Future<Map<String, String>> readAll(
          {required Map<String, String> options}) async =>
      {};

  @override
  Future<void> deleteAll({required Map<String, String> options}) async {}
}

void main() {
  const user = {
    'id': '5f3361fa-5df1-4572-968c-16a10641ce20',
    'email': 'client@fitclub.app',
    'role': 'client',
    'full_name': 'Mahmoud',
    'phone': null,
    'avatar_url': null,
    'status': 'active',
    'email_verified_at': '2026-12-20T07:04:00.000Z',
    'created_at': '2026-12-20T07:00:00.000Z',
  };

  const goalRow = {
    'id': 'b99b8814-ade9-45f1-bd3d-7b4b0d47cb87',
    'client_id': '5f3361fa-5df1-4572-968c-16a10641ce20',
    'goal': 'build_muscle',
    'weight_kg': '50.0',
    'height_cm': '170.0',
    'age': 23,
    'days_per_week': 4,
    'activity': 'moderate',
    'notes': null,
    'created_at': '2026-12-20T07:04:38.618Z',
    'injuries': <String>[],
    'place': 'home',
    'experience_level': null,
  };

  ({SessionGate gate, SignIn signIn}) wire({bool withAnswers = true}) {
    final tokens = InMemoryTokenStore();
    final client = MockClient((request) async {
      final path = request.url.path;
      Object? data;
      if (path.endsWith('/auth/login')) {
        data = {
          'access_token': 'access-1',
          'refresh_token': 'refresh-1',
          'token_type': 'bearer',
          'expires_in': 900,
          'refresh_expires_in': 2592000,
          'user': user,
        };
      } else if (path.endsWith('/auth/me')) {
        data = {'user': user, 'coach': null, 'subscription': null};
      } else if (path.endsWith('/client/goal-profile')) {
        data = {
          'latest': withAnswers ? goalRow : null,
          'history': withAnswers ? [goalRow] : <Object>[],
        };
      } else {
        return http.Response('{"error":{"code":"not_found","message":"no"}}', 404);
      }
      return http.Response(jsonEncode({'data': data}), 200,
          headers: {'content-type': 'application/json'});
    });
    final api = ApiClient(
        tokenStore: tokens, httpClient: client, baseUrl: 'https://api.test');
    final auth = AuthRepositoryImpl(AuthApiDataSource(api, tokens));
    final goals = ApiGoalProfileDataSource(api);
    return (
      gate: SessionGate(
        loadCurrentUser: LoadCurrentUser(auth),
        loadGoalProfile: LoadGoalProfile(goals),
      ),
      signIn: SignIn(auth),
    );
  }

  test('a client who signs in with answers on file opens the app', () async {
    final w = wire();
    final result = await w.signIn(email: 'client@fitclub.app', password: 'x');
    expect(result.isRight(), isTrue, reason: 'the sign-in itself succeeds');

    final decision = await w.gate.decide();
    expect(decision.destination, SessionDestination.clientStart);
  });

  test('a goal read that fails still opens the app', () async {
    final tokens = InMemoryTokenStore();
    final client = MockClient((request) async {
      final path = request.url.path;
      if (path.endsWith('/auth/login')) {
        return http.Response(
            jsonEncode({
              'data': {
                'access_token': 'a',
                'refresh_token': 'r',
                'token_type': 'bearer',
                'expires_in': 900,
                'refresh_expires_in': 100,
                'user': user,
              }
            }),
            200);
      }
      if (path.endsWith('/auth/me')) {
        return http.Response(
            jsonEncode({
              'data': {'user': user, 'coach': null, 'subscription': null}
            }),
            200);
      }
      return http.Response(
          jsonEncode({
            'error': {'code': 'role_forbidden', 'message': 'no'}
          }),
          403);
    });
    final api = ApiClient(
        tokenStore: tokens, httpClient: client, baseUrl: 'https://api.test');
    final auth = AuthRepositoryImpl(AuthApiDataSource(api, tokens));
    final gate = SessionGate(
      loadCurrentUser: LoadCurrentUser(auth),
      loadGoalProfile: LoadGoalProfile(ApiGoalProfileDataSource(api)),
    );
    await SignIn(auth)(email: 'client@fitclub.app', password: 'x');

    final decision = await gate.decide();
    expect(decision.destination, SessionDestination.clientStart,
        reason: 'a failed read is not a missing questionnaire');
  });

  test('a client with no answers yet is asked the questionnaire', () async {
    final w = wire(withAnswers: false);
    await w.signIn(email: 'client@fitclub.app', password: 'x');
    final decision = await w.gate.decide();
    expect(decision.destination, SessionDestination.clientQuestionnaire);
  });

  test('a token the keystore does not hand back still opens the app', () async {
    FlutterSecureStoragePlatform.instance = _ForgottenKeystore();
    final store = SecureTokenStore();
    // The cache is per process; a case that ran before must not leave a token
    // behind and hide the failure this covers.
    await store.clear();

    final client = MockClient((request) async {
      final path = request.url.path;
      Object? data;
      if (path.endsWith('/auth/login')) {
        data = {
          'access_token': 'access-1',
          'refresh_token': 'refresh-1',
          'token_type': 'bearer',
          'expires_in': 900,
          'refresh_expires_in': 2592000,
          'user': user,
        };
      } else if (path.endsWith('/auth/me')) {
        data = {'user': user, 'coach': null, 'subscription': null};
      } else if (path.endsWith('/client/goal-profile')) {
        data = {
          'latest': goalRow,
          'history': [goalRow],
        };
      } else {
        return http.Response('{"error":{"code":"not_found","message":"no"}}', 404);
      }
      return http.Response(jsonEncode({'data': data}), 200,
          headers: {'content-type': 'application/json'});
    });

    final api = ApiClient(
        tokenStore: store, httpClient: client, baseUrl: 'https://api.test');
    final auth = AuthRepositoryImpl(AuthApiDataSource(api, store));
    final gate = SessionGate(
      loadCurrentUser: LoadCurrentUser(auth),
      loadGoalProfile: LoadGoalProfile(ApiGoalProfileDataSource(api)),
    );

    final result = await SignIn(auth)(email: 'client@fitclub.app', password: 'x');
    expect(result.isRight(), isTrue, reason: 'the sign-in itself succeeds');
    expect(await FlutterSecureStorage().read(key: 'fitclub.access_token'), isNull,
        reason: 'the keystore hands nothing back, which is the phone this broke on');

    final decision = await gate.decide();
    expect(decision.destination, SessionDestination.clientStart,
        reason: 'a token the keystore lost is not a signed-out session');
    expect(routeForDecision(decision), '/home',
        reason: 'the walkthrough is where the sign-in used to end up');
  });
}
