import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/session/session_gate.dart';
import 'package:gym_app/core/ui/navigation/app_routes.dart';
import 'package:gym_app/core/ui/theme/app_theme.dart';
import 'package:gym_app/features/onboarding/presentation/screens/splash_screen.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

/// A gate with one answer, so the splash takes the same path a signed-in client
/// takes without touching a database.
class _Gate implements SessionGate {
  const _Gate(this.destination);

  final SessionDestination destination;

  @override
  Future<SessionDecision> decide() async => SessionDecision(destination);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<void> _pumpToSplash(WidgetTester tester, SessionGate gate) async {
  tester.view.physicalSize = const Size(720, 1600);
  tester.view.devicePixelRatio = 2.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: AppTheme.dark,
    locale: const Locale('ar'),
    supportedLocales: const [Locale('en'), Locale('ar')],
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    onGenerateRoute: AppRoutes.onGenerateRoute,
    home: SplashScreen(gate: gate),
  ));
}

void main() {
  testWidgets('the splash opens home without throwing', (tester) async {
    await _pumpToSplash(tester, const _Gate(SessionDestination.clientStart));
    // The hold starts only once the artwork is decoded, and decoding is real
    // async work the fake clock cannot advance: let it happen, then carry the
    // clock past the hold.
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await tester.pump();
    await tester.pump(SplashScreen.minimumHold + const Duration(milliseconds: 100));
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byType(SplashScreen), findsNothing);
  });

  testWidgets('the splash opens the walkthrough without throwing',
      (tester) async {
    await _pumpToSplash(tester, const _Gate(SessionDestination.onboarding));
    await tester.pump();
    await tester.pump(SplashScreen.minimumHold + const Duration(seconds: 1));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });
}
