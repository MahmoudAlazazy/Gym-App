// A live check against the real Supabase project, run only when the two values
// are supplied:
//   flutter test --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...
// It proves the app's own Supabase client reaches the project and decodes real
// rows. Without the values it skips, so the suite stays runnable offline.
import 'dart:io';

import 'package:fit_club_coach/core/config/app_config.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  if (!AppConfig.isConfigured) {
    test('live wiring is skipped without SUPABASE_URL and SUPABASE_ANON_KEY', () {
      // ignore: avoid_print
      print('live wiring: skipped, no credentials in this build');
    });
    return;
  }

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    // flutter_test installs an HttpClient that answers 400 to every request;
    // this check needs the real network.
    HttpOverrides.global = null;
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Supabase.initialize(
      url: AppConfig.supabaseUrl,
      anonKey: AppConfig.supabaseAnonKey,
    );
  });

  test('the app client reads the public coach list from the project', () async {
    final rows = await Supabase.instance.client
        .from('coaches')
        .select('id, headline, rating')
        .limit(5);
    // ignore: avoid_print
    print('coaches rows: ${rows.length} $rows');
    expect(rows, isA<List<Map<String, dynamic>>>());
  });

  test('a coach-only table refuses the anonymous client', () async {
    Object? error;
    try {
      await Supabase.instance.client.from('subscriptions').select('client_id').limit(1);
    } catch (e) {
      error = e;
    }
    // ignore: avoid_print
    print('subscriptions without a session: $error');
    expect(error, isNotNull, reason: 'RLS must refuse an anonymous read');
  });
}
