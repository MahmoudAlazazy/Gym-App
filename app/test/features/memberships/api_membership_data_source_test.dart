import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/network/api_client.dart';
import 'package:gym_app/core/network/token_store.dart';
import 'package:gym_app/features/memberships/data/datasources/api_membership_data_source.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

final List<String> _sent = <String>[];

ApiMembershipDataSource _source() => ApiMembershipDataSource(ApiClient(
      tokenStore: InMemoryTokenStore(),
      baseUrl: 'https://api.example.test',
      httpClient: MockClient((request) async {
        http.Response ok(Object data) =>
            http.Response(jsonEncode({'data': data}), 200,
                headers: {'content-type': 'application/json'});
        final path = request.url.path;
        if (path == '/api/v1/client/subscriptions' && request.method == 'GET') {
          return ok({
            'items': [
              {
                'id': 's1',
                'status': 'active',
                'plan_name': 'Monthly coaching',
                'price_cents': 50000,
                'interval_months': 1,
                'coach_name': 'API Coach',
                'coach_id': 'c1',
                'receipt_url': 'https://cdn.test/r.pdf',
                'current_period_end': '2027-01-14T18:10:28.328Z',
              },
              {
                'id': 's2',
                'status': 'pending',
                'plan_name': 'Monthly coaching',
                'price_cents': 50000,
                'interval_months': 1,
                'coach_name': 'API Coach',
                'coach_id': 'c1',
                'receipt_url': null,
              },
            ],
          });
        }
        if (path == '/api/v1/client/coaches/c1/plans') {
          return ok({
            'items': [
              {
                'id': 'p1',
                'name': 'Monthly coaching',
                'price_cents': 50000,
                'interval_months': 1,
                'sessions_per_month': 8,
                'features': ['Chat', 'Plan']
              },
            ],
          });
        }
        if (path == '/api/v1/client/subscriptions' &&
            request.method == 'POST') {
          _sent.add(request.body);
          return ok({
            'subscription': {'id': 's3', 'status': 'pending'}
          });
        }
        return http.Response('{}', 404);
      }),
    ));

void main() {
  setUp(_sent.clear);

  test('the active membership and a waiting receipt are kept apart', () async {
    final offers = await _source().load();
    expect(offers.active!.planName, 'Monthly coaching');
    expect(offers.active!.isActive, isTrue);
    expect(offers.active!.priceMinor, 50000);
    expect(offers.active!.renewsOn, isNotNull);
    expect(offers.pending!.isPending, isTrue);
    expect(offers.coachName, 'API Coach');
  });

  test('the plans offered are that coach\'s own, priced in minor units',
      () async {
    final offers = await _source().load();
    final plan = offers.plans.single;
    expect(plan.id, 'p1');
    expect(plan.coachId, 'c1');
    expect(plan.priceMinor, 50000);
    expect(plan.sessionsPerMonth, 8);
    expect(plan.features, ['Chat', 'Plan']);
  });

  test(
      'submitting a receipt sends the plan, the coach and the receipt, nothing else',
      () async {
    final offers = await _source().load();
    await _source().submit(
        plan: offers.plans.single, receiptPath: 'https://cdn.test/r2.pdf');
    final body = jsonDecode(_sent.single) as Map<String, dynamic>;
    expect(body['plan_id'], 'p1');
    // A plan the club owns has no coach of its own, so the subscription names
    // the coach whose page it was bought from.
    expect(body['coach_id'], 'c1');
    expect(body['receipt_url'], 'https://cdn.test/r2.pdf');
    expect(body.containsKey('status'), isFalse);
  });
}
