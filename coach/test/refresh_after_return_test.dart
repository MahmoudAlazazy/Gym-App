import 'package:fit_club_coach/core/di/app_scope.dart';
import 'package:fit_club_coach/core/ui/theme/app_theme.dart';
import 'package:fit_club_coach/features/auth/presentation/session_controller.dart';
import 'package:fit_club_coach/features/clients/domain/coach_client.dart';
import 'package:fit_club_coach/features/home/presentation/home_controller.dart';
import 'package:fit_club_coach/features/home/presentation/screens/home_screen.dart';
import 'package:fit_club_coach/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fixtures/seeded_backend.dart';

/// A session assigned from a client's screen changes today's count and the next
/// session, so the dashboard has to read them again when he comes back. It used
/// to keep the numbers it loaded on the way in.
class _CountingBackend extends SeededBackend {
  int clientReads = 0;

  @override
  Future<List<CoachClient>> loadClients() async {
    clientReads++;
    return super.loadClients();
  }
}

void main() {
  testWidgets('the dashboard reloads its numbers after a client screen', (tester) async {
    tester.view.physicalSize = const Size(672, 1456);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    final backend = _CountingBackend();
    final session = SessionController(backend);
    await session.restore();
    final home = HomeController(
      clients: backend,
      assignments: backend,
      meals: backend,
      // The fixture lives on one fixed day; the dashboard must ask about that day.
      clock: () => seedNow,
    );
    await home.load();
    expect(backend.clientReads, 1);

    await tester.pumpWidget(
      AppScope.demo(
        backend: backend,
        child: MaterialApp(
          theme: AppTheme.dark,
          locale: const Locale('ar'),
          supportedLocales: const [Locale('en'), Locale('ar')],
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: HomeScreen(controller: home, session: session),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // open the first client's screen from the dashboard and come back
    final firstClient = find.text('نور الشربيني').first;
    await tester.tap(firstClient);
    await tester.pumpAndSettle();
    tester.state<NavigatorState>(find.byType(Navigator).first).pop();
    await tester.pumpAndSettle();

    expect(backend.clientReads, greaterThan(1),
        reason: 'the dashboard kept the numbers it loaded on the way in');
  });
}
