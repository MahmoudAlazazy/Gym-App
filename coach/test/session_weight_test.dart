import 'package:fit_club_coach/core/demo/demo_backend.dart';
import 'package:fit_club_coach/core/di/app_scope.dart';
import 'package:fit_club_coach/core/ui/theme/app_theme.dart';
import 'package:fit_club_coach/core/ui/widgets/script_text.dart';
import 'package:fit_club_coach/features/sessions/domain/coach_session.dart';
import 'package:fit_club_coach/features/sessions/presentation/screens/session_editor_screen.dart';
import 'package:fit_club_coach/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/frozen_clock.dart';

/// The weight the coach typed survives the edit sheet.
///
/// The sheet prefills the weight field with the label the row shows, unit and
/// all ("42.5 كجم"), and saving read that field with `double.tryParse`, which
/// answers null for anything that is not a bare number. So opening an exercise
/// to change its sets and pressing save silently dropped the weight: the row
/// came back with no kilos and the client was handed a session without them.
void main() {
  freezeClock();

  const session = CoachSession(
    id: 's-1',
    title: 'جسم كامل',
    level: 'intermediate',
    exercises: [
      SessionExercise(
        name: 'سكوات',
        sets: 3,
        reps: '10',
        restSeconds: 60,
        targetWeightKg: 42.5,
      ),
    ],
  );

  Future<void> open(WidgetTester tester) async {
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
        home: const SessionEditorScreen(session: session),
      ),
    ));
    await tester.pumpAndSettle();
  }

  /// `ScriptText` wraps the separators in directional isolates, so the row's
  /// line is matched by what it says rather than by one exact string.
  bool showsWeight(WidgetTester tester, String weight) => tester
      .widgetList<ScriptText>(find.byType(ScriptText))
      .any((t) => t.text.contains(weight));

  testWidgets('editing the sets keeps the weight that was already there',
      (tester) async {
    await open(tester);
    expect(showsWeight(tester, '42.5'), isTrue, reason: 'the row starts with it');

    await tester.tap(find.byIcon(Icons.edit_outlined));
    await tester.pumpAndSettle();

    // Change only the sets, the way a coach correcting one number would.
    await tester.enterText(
        find.byKey(const ValueKey<String>('exercise-sets')), '4');
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey<String>('exercise-save')));
    await tester.pumpAndSettle();

    expect(showsWeight(tester, '42.5'), isTrue,
        reason: 'the weight was dropped when the sheet was saved');
    expect(showsWeight(tester, '4 × 10'), isTrue, reason: 'the sets did change');
  });

  testWidgets('a weight typed fresh is read the same way', (tester) async {
    await open(tester);
    await tester.tap(find.byIcon(Icons.edit_outlined));
    await tester.pumpAndSettle();

    final weight = find.byKey(const ValueKey<String>('exercise-weight'));
    await tester.enterText(weight, '50');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('exercise-save')));
    await tester.pumpAndSettle();

    expect(showsWeight(tester, '50 كجم'), isTrue);
    expect(showsWeight(tester, '42.5'), isFalse);
  });
}
