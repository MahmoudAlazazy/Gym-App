import 'package:fit_club_coach/core/demo/demo_backend.dart';
import 'package:fit_club_coach/core/di/app_scope.dart';
import 'package:fit_club_coach/core/ui/theme/app_theme.dart';
import 'package:fit_club_coach/features/auth/presentation/session_cubit.dart';
import 'package:fit_club_coach/features/home/presentation/home_cubit.dart';
import 'package:fit_club_coach/features/home/presentation/screens/home_screen.dart';
import 'package:fit_club_coach/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'support/frozen_clock.dart';

/// A dashboard whose read failed must say so. Four zeros mean "this coach has
/// nobody", which is a different sentence from "we could not reach the server".
void main() {
  freezeClock();
  testWidgets('a failed dashboard read says so instead of showing zeros', (tester) async {
    tester.view.physicalSize = const Size(672, 1456);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    final backend = DemoBackend(instant: true, failReads: true);
    final session = SessionCubit(backend);
    await session.restore();
    final home = HomeCubit(clients: backend, assignments: backend, meals: backend);
    await home.load();
    expect(home.hasFailed, isTrue, reason: 'the fixture fails every read');

    await tester.pumpWidget(
      AppScope.demo(
        backend: backend,
        child: MaterialApp(
          theme: AppTheme.dark,
          locale: const Locale('en'),
          supportedLocales: const [Locale('en'), Locale('ar')],
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: HomeScreen(controller: home, session: session),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final l = AppLocalizations.of(tester.element(find.byType(HomeScreen)));
    expect(find.text(l.loadErrorTitle), findsOneWidget);
    expect(find.text(l.retry), findsOneWidget);
  });
}
