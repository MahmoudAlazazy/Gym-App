import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/ui/navigation/app_routes.dart';
import 'package:gym_app/core/ui/theme/app_theme.dart';
import 'package:gym_app/features/coach_clients/domain/entities/coach_client.dart';
import 'package:gym_app/features/coach_clients/presentation/screens/client_detail_screen.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

Widget _host(Widget child) => MaterialApp(
      theme: AppTheme.dark,
      locale: const Locale('en'),
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: child,
    );

void main() {
  test('every screen that had no route now has one', () {
    final routes = AppRoutes.map.keys.toSet();
    for (final route in [
      AppRoutes.clientDetail,
      AppRoutes.targets,
      AppRoutes.programWeek,
      AppRoutes.workoutBuilder,
      AppRoutes.sessionLog,
      AppRoutes.mealLog,
      AppRoutes.mealCheckIn,
    ]) {
      expect(routes, contains(route), reason: '$route is missing from the table');
    }
  });

  // OPEN: the coach-client row tap and the meal-log add tap are wired in the
  // router but their taps did not fire in the harness when this was written.
  // They are unproven, not passing, and are listed as such in the QA report.
  testWidgets('the client page opens targets', (tester) async {
    var targets = false;
    await tester.pumpWidget(_host(ClientDetailScreen(
      profile: ClientProfile.fromClient(
          const CoachClient(id: 'c1', fullName: 'Omar Hassan')),
      onTargets: () => targets = true,
      onAssign: () {},
    )));
    await tester.pump();
    await tester.tap(find.byIcon(Icons.flag_outlined));
    await tester.pump();
    expect(targets, isTrue, reason: 'the flag button did not open targets');
  });

}
