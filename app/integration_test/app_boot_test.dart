import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/app.dart';
import 'package:gym_app/core/i18n/locale_controller.dart';
import 'package:gym_app/core/session/session_decision_store.dart';
import 'package:integration_test/integration_test.dart';

/// The one test that runs on a device rather than in the widget harness: the
/// real app, the real plugins, the real first frame.
///
/// It runs with `flutter test integration_test` on a connected device or an
/// emulator. The CI runner has neither, so it is not part of the workflow; it
/// is the check to run before handing a build to anyone.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('the app reaches its first screen', (tester) async {
    final locales = LocaleController();
    await locales.load();

    await tester.pumpWidget(
      GymApp(locales: locales, decisions: SessionDecisionStore()),
    );

    // The splash hands over to the first screen on its own; give the plugins
    // and the route change the frames they need.
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 200));
      if (find.byType(Scaffold).evaluate().isNotEmpty) break;
    }

    expect(find.byType(MaterialApp), findsOneWidget);
    expect(find.byType(Scaffold), findsWidgets,
        reason: 'the app has to paint a screen, not stay on a blank frame');
  });
}
