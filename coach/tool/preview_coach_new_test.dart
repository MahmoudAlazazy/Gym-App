// Previews of the two screens the coach app gained, drawn from the real
// screens with a fake API. Run with:
//
//   flutter test tool/preview_coach_new_test.dart --update-goldens
import 'dart:convert';
import 'dart:io';

import 'package:fit_club_coach/core/network/api_client.dart';
import 'package:fit_club_coach/core/network/token_store.dart';
import 'package:fit_club_coach/core/ui/theme/app_theme.dart';
import 'package:fit_club_coach/features/form_checks/data/api_form_checks_repository.dart';
import 'package:fit_club_coach/features/form_checks/presentation/form_checks_controller.dart';
import 'package:fit_club_coach/features/form_checks/presentation/screens/form_checks_screen.dart';
import 'package:fit_club_coach/features/memberships/data/api_memberships_repository.dart';
import 'package:fit_club_coach/features/memberships/presentation/memberships_controller.dart';
import 'package:fit_club_coach/features/memberships/presentation/screens/memberships_screen.dart';
import 'package:fit_club_coach/features/memberships/presentation/screens/plans_screen.dart';
import 'package:fit_club_coach/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

Future<void> _loadFonts() async {
  Future<void> load(String family, List<String> assets) async {
    final loader = FontLoader(family);
    for (final asset in assets) {
      loader.addFont(rootBundle.load(asset));
    }
    await loader.load();
  }

  await load('Inter', [
    'assets/fonts/Inter-400.ttf',
    'assets/fonts/Inter-500.ttf',
    'assets/fonts/Inter-600.ttf',
    'assets/fonts/Inter-700.ttf',
  ]);
  await load('Cairo', [
    'assets/fonts/Cairo-400.ttf',
    'assets/fonts/Cairo-600.ttf',
    'assets/fonts/Cairo-700.ttf',
  ]);
  await load('BarlowCondensed', [
    'assets/fonts/BarlowCondensed-700.ttf',
    'assets/fonts/BarlowCondensed-800.ttf',
  ]);
  final iconFile =
      File('/tmp/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  if (iconFile.existsSync()) {
    final bytes = await iconFile.readAsBytes();
    await (FontLoader('MaterialIcons')..addFont(Future.value(ByteData.view(bytes.buffer))))
        .load();
  }
}

ApiClient _client(Map<String, Object> routes) => ApiClient(
      tokenStore: InMemoryTokenStore(),
      baseUrl: 'https://api.example.test',
      httpClient: MockClient((request) async {
        for (final entry in routes.entries) {
          if (request.url.path == entry.key) {
            return http.Response(jsonEncode({'data': entry.value}), 200,
                headers: {'content-type': 'application/json'});
          }
        }
        return http.Response('{"error":{"code":"not_found","message":"no"}}', 404);
      }),
    );

Future<void> _shoot(WidgetTester tester, String name, Widget screen) async {
  tester.view.physicalSize = const Size(824, 1900);
  tester.view.devicePixelRatio = 2.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: AppTheme.dark,
    locale: const Locale('ar'),
    supportedLocales: const [Locale('ar'), Locale('en')],
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    home: screen,
  ));
  await tester.pump(const Duration(milliseconds: 300));
  await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/$name.png'));
}

void main() {
  setUpAll(_loadFonts);

  testWidgets('preview: form checks waiting', (tester) async {
    final repo = ApiFormChecksRepository(_client({
      '/api/v1/coach/form-checks': {
        'items': [
          {
            'id': 'a', 'client_id': 'c1', 'client_name': 'سيف الدين', 'exercise': 'سكوات',
            'video_url': 'https://example.test/a.mp4', 'note': 'ركبتي بتوجعني في النزول',
            'status': 'pending', 'reply': null, 'replied_at': null,
            'created_at': '2026-12-15T09:00:00Z', 'duration_seconds': 42, 'watched_at': null,
          },
          {
            'id': 'b', 'client_id': 'c2', 'client_name': 'نهى مصطفى', 'exercise': 'بنش برس',
            'video_url': 'https://example.test/b.mp4', 'note': null,
            'status': 'reviewed', 'reply': 'كوعك يبقى جوه',
            'replied_at': '2026-12-14T18:00:00Z',
            'created_at': '2026-12-14T10:00:00Z', 'duration_seconds': 95,
            'watched_at': '2026-12-14T17:00:00Z',
          },
        ],
      },
    }));
    final controller = FormChecksController(repo);
    await controller.load();
    await _shoot(tester, 'pv-coach-form-checks', FormChecksScreen(controller: controller));
  });

  testWidgets('preview: memberships and earnings', (tester) async {
    final repo = ApiMembershipsRepository(_client({
      '/api/v1/coach/subscriptions': {
        'items': [
          {
            'id': 's1', 'status': 'active', 'started_at': '2026-12-15T20:04:48Z',
            'current_period_end': '2027-03-15T20:04:48Z', 'client_name': '3zaZy',
            'plan_name': '3 شهور', 'price_cents': 120000, 'currency': 'EGP',
          },
          {
            'id': 's2', 'status': 'pending', 'started_at': '2026-12-14T20:04:48Z',
            'current_period_end': null, 'client_name': 'سيف الدين',
            'plan_name': 'شهر', 'price_cents': 45000, 'currency': 'EGP',
          },
        ],
      },
      '/api/v1/coach/earnings': {
        'commission_percent': 12.5, 'currency': 'EGP', 'gross_cents': 240000,
        'commission_cents': 30000, 'net_cents': 210000, 'payments': 2,
      },
    }));
    final controller = MembershipsController(repo);
    await controller.loadMemberships();
    await _shoot(tester, 'pv-coach-memberships', MembershipsScreen(controller: controller));
  });

  testWidgets('preview: my plans', (tester) async {
    final repo = ApiMembershipsRepository(_client({
      '/api/v1/coach/plans': {
        'items': [
          {
            'id': 'p1', 'name': 'شهر', 'description': 'قوة', 'price_cents': 45000,
            'currency': 'EGP', 'interval_months': 1, 'sessions_per_month': 4,
            'features': ['4 حصص', 'متابعة أسبوعية'], 'is_active': true, 'sort_order': 1,
          },
          {
            'id': 'p2', 'name': '3 شهور', 'price_cents': 120000, 'currency': 'EGP',
            'interval_months': 3, 'sessions_per_month': 12,
            'features': ['12 حصة', 'متابعة أسبوعية'], 'is_active': true, 'sort_order': 2,
          },
          {
            'id': 'p3', 'name': 'خطة قديمة', 'price_cents': 10000, 'currency': 'EGP',
            'interval_months': 1, 'features': <String>[], 'is_active': false, 'sort_order': 3,
          },
        ],
      },
    }));
    final controller = MembershipsController(repo);
    await controller.loadPlans();
    await _shoot(tester, 'pv-coach-plans', PlansScreen(controller: controller));
  });
}
