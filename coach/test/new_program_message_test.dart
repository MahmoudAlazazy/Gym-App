import 'package:fit_club_coach/core/demo/demo_backend.dart';
import 'package:fit_club_coach/core/di/app_scope.dart';
import 'package:fit_club_coach/core/ui/theme/app_theme.dart';
import 'package:fit_club_coach/core/ui/widgets/primary_button.dart';
import 'package:fit_club_coach/core/ui/widgets/script_text.dart';
import 'package:fit_club_coach/features/programs/presentation/screens/new_program_screen.dart';
import 'package:fit_club_coach/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/frozen_clock.dart';

/// A save that refuses says why, where the thumb already is.
///
/// The message used to be the last thing in the form, under the day cards,
/// while the button sat in the bar: pressing save looked like nothing happened
/// unless he scrolled to the bottom. It is above the button now.
void main() {
  freezeClock();

  Future<void> openAndRefuse(WidgetTester tester) async {
    tester.view.physicalSize = const Size(672, 1456);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(AppScope.demo(
      backend: DemoBackend(instant: true),
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.dark,
        locale: const Locale('ar'),
        supportedLocales: const [Locale('en'), Locale('ar')],
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: const NewProgramScreen(),
      ),
    ));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).first, 'تضخيم أ');
    await tester.pumpAndSettle();
    await tester.tap(find.byType(PrimaryButton));
    await tester.pumpAndSettle();
  }

  testWidgets('the reason is on screen, above the button, with no scrolling',
      (tester) async {
    await openAndRefuse(tester);

    final message = find.byWidgetPredicate(
        (w) => w is ScriptText && w.text.contains('أضف تمرينًا واحدًا على الأقل'));
    expect(message, findsOneWidget);

    // Inside the frame, and above the button that did nothing.
    final screen = tester.view.physicalSize / tester.view.devicePixelRatio;
    final where = tester.getRect(message);
    expect(where.top, greaterThanOrEqualTo(0));
    expect(where.bottom, lessThanOrEqualTo(screen.height));
    expect(where.bottom, lessThan(tester.getRect(find.byType(PrimaryButton)).top));
  });

  testWidgets('and it is gone from the end of the form', (tester) async {
    await openAndRefuse(tester);

    // Scrolled to the very bottom, the form's last line is the add-day button,
    // not the message: it is not in two places at once.
    await tester.drag(find.byType(ListView).first, const Offset(0, -600));
    await tester.pumpAndSettle();
    final message = find.byWidgetPredicate(
        (w) => w is ScriptText && w.text.contains('أضف تمرينًا واحدًا على الأقل'));
    expect(message, findsOneWidget);
  });
}
