import 'dart:convert';

import 'package:fit_club_coach/core/network/api_client.dart';
import 'package:fit_club_coach/core/network/token_store.dart';
import 'package:fit_club_coach/features/coach_onboarding/data/api_coach_application_repository.dart';
import 'package:fit_club_coach/features/coach_onboarding/domain/entities/coach_application.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

final List<String> _sent = <String>[];

Future<ApiCoachApplicationRepository> _repo({bool signedIn = true}) async {
  final tokens = SessionAwareTokenStore(InMemoryTokenStore());
  if (signedIn) {
    await tokens.save(accessToken: 'a-token', refreshToken: 'a-refresh');
  }
  return ApiCoachApplicationRepository(
    ApiClient(
      tokenStore: tokens,
      baseUrl: 'https://api.example.test',
      httpClient: MockClient((request) async {
        http.Response ok(Object data) => http.Response(jsonEncode({'data': data}), 200,
            headers: {'content-type': 'application/json'});
        final path = request.url.path;
        if (path == '/api/v1/coach/application' && request.method == 'GET') {
          return ok({
            'draft': {
              'status': 'draft',
              'full_name': 'Draft Coach',
              'email': 'coach@example.test',
              'phone': '+201000000001',
              'date_of_birth': '1998-04-02',
              'country': 'EG',
              'specialities': ['strength'],
              'years_experience': 6,
              'bio': 'Ten years coaching.',
              'verification_url': 'https://cdn.test/cert.pdf',
              'review_note': null,
            },
            'latest': null,
            'submitted': null,
          });
        }
        if (path == '/api/v1/coach/application/draft' && request.method == 'PUT') {
          _sent.add(request.body);
          return ok({'application': {'status': 'draft'}});
        }
        if (path == '/api/v1/coach/application' && request.method == 'POST') {
          _sent.add(request.body);
          return ok({'application': {'status': 'pending'}});
        }
        if (path == '/api/v1/auth/register') {
          _sent.add(request.body);
          return ok({'user': {'id': 'u1'}, 'tokens': {'access_token': 'x'}});
        }
        return http.Response('{}', 404);
      }),
    ),
    tokens,
  );
}

void main() {
  setUp(_sent.clear);

  test('the signed-in answer comes from the one shared token store', () async {
    expect((await _repo()).hasSession, isTrue);
    expect((await _repo(signedIn: false)).hasSession, isFalse);
  });

  test('a saved application comes back as the draft the coach left', () async {
    final application = await (await _repo()).loadMine();
    expect(application!.fullName, 'Draft Coach');
    expect(application.dateOfBirth, DateTime(1998, 4, 2));
    expect(application.specialities, ['strength']);
    expect(application.status, CoachApplicationStatus.draft);
    expect(application.verificationPath, 'https://cdn.test/cert.pdf');
    expect(application.canSubmit, isTrue);
  });

  test('saving sends only what was filled in, and never a status', () async {
    await (await _repo()).save(const CoachApplication(fullName: 'Draft Coach', country: 'EG'));
    final body = jsonDecode(_sent.single) as Map<String, dynamic>;
    expect(body['full_name'], 'Draft Coach');
    expect(body['country'], 'EG');
    expect(body.containsKey('status'), isFalse);
    expect(body.containsKey('bio'), isFalse);
  });

  test('submitting sends the draft as the application', () async {
    await (await _repo()).submit();
    final body = jsonDecode(_sent.single) as Map<String, dynamic>;
    expect(body['full_name'], 'Draft Coach');
    expect(body['date_of_birth'], '1998-04-02');
    expect(body['specialities'], ['strength']);
    expect(body['verification_url'], 'https://cdn.test/cert.pdf');
    expect(body.containsKey('status'), isFalse);
  });

  test('creating the account asks for the coach role', () async {
    expect(await (await _repo(signedIn: false)).createAccount(email: 'coach@example.test', password: 'Str0ngPassw0rd'), isTrue);
    final body = jsonDecode(_sent.single) as Map<String, dynamic>;
    expect(body['role'], 'coach');
    expect(body['email'], 'coach@example.test');
  });
}
