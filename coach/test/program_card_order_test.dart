import 'package:fit_club_coach/core/demo/demo_backend.dart';
import 'package:fit_club_coach/core/di/app_scope.dart';
import 'package:fit_club_coach/core/ui/theme/app_theme.dart';
import 'package:fit_club_coach/core/ui/theme/app_typography.dart';
import 'package:fit_club_coach/core/ui/widgets/script_text.dart';
import 'package:fit_club_coach/features/programs/presentation/screens/programs_screen.dart';
import 'package:fit_club_coach/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'support/frozen_clock.dart';

/// What a reader sees on the program card's fact line, checked two ways:
/// the facts keep their order, and inside a fact the number sits where Arabic
/// puts it. A mirrored line passes a centre-to-centre test, so the second check
/// measures the glyph boxes themselves rather than the widget tree.
void main() {
  freezeClock();
  testWidgets('the program facts keep their order in Arabic', (tester) async {
    tester.view.physicalSize = const Size(672, 1456);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      AppScope.demo(
        backend: DemoBackend(instant: true, at: DateTime(2026, 12, 14, 18, 30)),
        child: MaterialApp(
          theme: AppTheme.dark,
          locale: const Locale('ar'),
          supportedLocales: const [Locale('en'), Locale('ar')],
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: const ProgramsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // The first demo program is 4 weeks with 12 training days. In an Arabic
    // screen the weeks fact is the rightmost of the three.
    final weeks = find.textContaining('أسابيع').first;
    final days = find.textContaining('يوم تمرين').first;
    expect(tester.getCenter(weeks).dx, greaterThan(tester.getCenter(days).dx),
        reason: 'the weeks fact sits to the right of the training-days fact');
  });

  test('inside a fact the number sits where Arabic puts it', () {
    // The exact string the card builds for a 4-week program, laid out by the
    // same engine, with the same isolation ScriptText applies.
    const fact = '4 أسابيع';
    final text = ScriptText.isolateRuns(fact);
    final painter = TextPainter(
      text: TextSpan(text: text, style: AppTypography.caption.copyWith(fontSize: 10.5)),
      textDirection: TextDirection.rtl,
    )..layout();

    final digitStart = text.indexOf('4');
    final digitBox = painter.getBoxesForSelection(
      TextSelection(baseOffset: digitStart, extentOffset: digitStart + 1),
    ).first;
    final wordStart = text.indexOf('أسابيع');
    final wordBox = painter.getBoxesForSelection(
      TextSelection(baseOffset: wordStart, extentOffset: wordStart + 'أسابيع'.length),
    ).first;

    expect(digitBox.left, greaterThan(wordBox.right),
        reason: 'the numeral is to the right of its noun, so the line reads "4 أسابيع"');
  });
}
