import 'dart:convert';

import 'package:fit_club_coach/core/network/api_client.dart';
import 'package:fit_club_coach/core/network/token_store.dart';
import 'package:fit_club_coach/features/memberships/data/api_memberships_repository.dart';
import 'package:fit_club_coach/features/memberships/domain/coach_plan.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

final List<String> _sent = <String>[];

ApiMembershipsRepository _repo() => ApiMembershipsRepository(ApiClient(
      tokenStore: InMemoryTokenStore(),
      baseUrl: 'https://api.example.test',
      httpClient: MockClient((request) async {
        http.Response ok(Object data) => http.Response(jsonEncode({'data': data}), 200,
            headers: {'content-type': 'application/json'});
        final path = request.url.path;
        if (path == '/api/v1/coach/plans' && request.method == 'GET') {
          return ok({
            'items': [
              {
                'id': 'p1',
                'name': 'Monthly',
                'description': 'Strength',
                'price_cents': 45000,
                'currency': 'EGP',
                'interval_months': 1,
                'sessions_per_month': 4,
                'features': ['4 sessions', 'Weekly follow-up'],
                'is_active': true,
                'sort_order': 1,
              },
              {
                'id': 'p2',
                'name': 'Old tier',
                'price_cents': 10000,
                'interval_months': 3,
                'features': <String>[],
                'is_active': false,
                'sort_order': 2,
              },
            ],
          });
        }
        if (path == '/api/v1/coach/plans' && request.method == 'POST') {
          _sent.add('POST ${request.body}');
          return ok({'plan': {'id': 'p3'}});
        }
        if (path.startsWith('/api/v1/coach/plans/') && request.method == 'PATCH') {
          _sent.add('PATCH ${request.body}');
          return ok({'plan': {'id': 'p1'}});
        }
        if (path.startsWith('/api/v1/coach/plans/') && request.method == 'DELETE') {
          _sent.add('DELETE $path');
          return ok({'status': 'retired'});
        }
        if (path == '/api/v1/coach/subscriptions') {
          return ok({
            'items': [
              {
                'id': 's1',
                'status': 'active',
                'started_at': '2026-12-15T20:04:48Z',
                'current_period_end': '2027-03-15T20:04:48Z',
                'client_name': '3zaZy',
                'client_email': 'a@b.test',
                'plan_name': '3 Months',
                'price_cents': 120000,
                'currency': 'EGP',
              },
            ],
          });
        }
        if (path == '/api/v1/coach/earnings') {
          return ok({
            'commission_percent': 12.5,
            'currency': 'EGP',
            'gross_cents': 240000,
            'commission_cents': 30000,
            'net_cents': 210000,
            'payments': 2,
          });
        }
        return http.Response('{"error":{"code":"not_found","message":"no"}}', 404);
      }),
    ));

void main() {
  test('plans arrive with price, length, features and whether they are on sale', () async {
    final plans = await _repo().plans();
    expect(plans.length, 2);
    expect(plans.first.name, 'Monthly');
    expect(plans.first.priceCents, 45000);
    expect(plans.first.intervalMonths, 1);
    expect(plans.first.sessionsPerMonth, 4);
    expect(plans.first.features, ['4 sessions', 'Weekly follow-up']);
    expect(plans.last.isActive, isFalse);
  });

  test('a new tier is posted with its length, an edit patches in place', () async {
    _sent.clear();
    final repo = _repo();
    await repo.savePlan(const CoachPlanDraft(
      name: '  Premium ',
      priceCents: 200000,
      intervalMonths: 6,
      sessionsPerMonth: 12,
      features: ['12 sessions'],
    ));
    final post = jsonDecode(_sent.single.substring(5)) as Map<String, dynamic>;
    expect(post['name'], 'Premium');
    expect(post['price_cents'], 200000);
    expect(post['interval_months'], 6);
    expect(post['sessions_per_month'], 12);

    _sent.clear();
    await repo.savePlan(const CoachPlanDraft(
      id: 'p1',
      name: 'Monthly',
      priceCents: 50000,
      intervalMonths: 3,
    ));
    expect(_sent.single.startsWith('PATCH '), isTrue);
    final patch = jsonDecode(_sent.single.substring(6)) as Map<String, dynamic>;
    expect(patch['price_cents'], 50000);
    expect(patch['interval_months'], 3);
  });

  test('retiring a tier takes it off the list without losing it', () async {
    _sent.clear();
    await _repo().retirePlan('p1');
    expect(_sent.single, 'DELETE /api/v1/coach/plans/p1');
  });

  test('memberships and earnings carry who holds what and what it pays', () async {
    final repo = _repo();
    final subs = await repo.subscriptions();
    expect(subs.single.clientName, '3zaZy');
    expect(subs.single.isActive, isTrue);
    final earnings = await repo.earnings();
    expect(earnings.netCents, 210000);
    expect(earnings.commissionPercent, 12.5);
    expect(earnings.payments, 2);
  });
}
