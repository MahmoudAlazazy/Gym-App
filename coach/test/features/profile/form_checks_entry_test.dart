import 'package:fit_club_coach/core/demo/demo_backend.dart';
import 'package:fit_club_coach/core/di/app_scope.dart';
import 'package:fit_club_coach/core/ui/theme/app_theme.dart';
import 'package:fit_club_coach/features/auth/presentation/session_cubit.dart';
import 'package:fit_club_coach/features/form_checks/presentation/screens/form_checks_screen.dart';
import 'package:fit_club_coach/features/profile/presentation/profile_controller.dart';
import 'package:fit_club_coach/features/profile/presentation/screens/profile_screen.dart';
import 'package:fit_club_coach/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import '../../support/frozen_clock.dart';

/// The coach's way into the form-check queue.
///
/// The two screens existed with no route to them, so this pins the one row that
/// opens the list: it is on the profile, it carries the same label the client
/// app uses, and tapping it lands on FormChecksScreen.
void main() {
  freezeClock();
  testWidgets('the profile opens the form-check list', (tester) async {
    final demo = DemoBackend(instant: true, at: DateTime(2026, 12, 14, 18, 30));
    final session = SessionCubit(demo);
    await session.restore();

    // A phone-shaped surface, so the row is where it is on a real screen.
    tester.view.physicalSize = const Size(672, 1456);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      AppScope.demo(
        backend: demo,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.dark,
          locale: const Locale('ar'),
          supportedLocales: const [Locale('en'), Locale('ar')],
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: ProfileScreen(
            controller: ProfileController(session),
            session: session,
            demo: true,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // The row is there, under its own section, with the client app's label.
    final row = find.text('مراجعة الأداء');
    expect(row, findsWidgets);
    expect(find.text('المزيد'), findsOneWidget);

    await tester.ensureVisible(row.last);
    await tester.pumpAndSettle();
    await tester.tap(row.last);
    await tester.pumpAndSettle();

    expect(find.byType(FormChecksScreen), findsOneWidget);
  });
}
