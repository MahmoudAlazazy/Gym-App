import 'package:fit_club_coach/core/di/app_scope.dart';
import 'package:fit_club_coach/core/session/coach_gate.dart';
import 'package:fit_club_coach/core/ui/theme/app_theme.dart';
import 'package:fit_club_coach/features/clients/domain/coach_client.dart';
import 'package:fit_club_coach/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fixtures/seeded_backend.dart';
import 'support/frozen_clock.dart';

/// A session assigned from a client's screen changes today's count and the next
/// session, so the dashboard has to read them again when he comes back to it.
/// The re-read lives in the shell, which is what this test builds: coming back
/// to the home tab asks the dashboard for its numbers again.
class _CountingBackend extends SeededBackend {
  int clientReads = 0;

  @override
  Future<List<CoachClient>> loadClients() async {
    clientReads++;
    return super.loadClients();
  }
}

void main() {
  freezeClock();
  setUp(() => SharedPreferences.setMockInitialValues({'coach_walkthrough_seen': true}));

  testWidgets('the dashboard reloads its numbers after a client screen', (tester) async {
    tester.view.physicalSize = const Size(672, 1456);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    final backend = _CountingBackend();
    await tester.pumpWidget(
      AppScope.demo(
        backend: backend,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.dark,
          locale: const Locale('ar'),
          supportedLocales: const [Locale('en'), Locale('ar')],
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: const CoachGate(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final readsOnArrival = backend.clientReads;
    expect(readsOnArrival, greaterThan(0), reason: 'the dashboard read its numbers');

    // To the clients tab and back: the shell re-reads the tab he returns to.
    await tester.tap(find.byKey(const ValueKey<String>('nav-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('nav-0')));
    await tester.pumpAndSettle();

    expect(backend.clientReads, greaterThan(readsOnArrival),
        reason: 'the dashboard kept the numbers it loaded on the way in');
  });
}
