import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/ui/widgets/script_text.dart';

/// A number, a unit or an English word inside an Arabic line must keep its own
/// order: the paragraph direction is the Arabic one, not the run's.
void main() {
  const lri = '\u2066';
  const pdi = '\u2069';

  test('a number and its unit are isolated together', () {
    expect(ScriptText.isolateRuns('45 min • 4 exercises'),
        '${lri}45 min • 4 exercises$pdi');
  });

  test('a measurement keeps the unit after the number', () {
    expect(ScriptText.isolateRuns('7.8 t'), '${lri}7.8 t$pdi');
  });

  test('Arabic words stay outside the isolate', () {
    // The separator travels with the run it precedes, which keeps the phrase
    // as one unit instead of letting the paragraph reorder around it.
    final out = ScriptText.isolateRuns('16 ست · 4.1t');
    expect(out, '${lri}16$pdi ست · ${lri}4.1t$pdi');
  });

  test('a pure Arabic string is untouched', () {
    expect(ScriptText.isolateRuns('التمرين بكرة'), 'التمرين بكرة');
  });

  test('a price keeps its currency inside the isolate', () {
    expect(ScriptText.isolateRuns('السعر 1,299 جنيه'),
        'السعر ${lri}1,299$pdi جنيه');
  });

  testWidgets('the isolate is applied only in a right-to-left screen',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(body: ScriptText('التمرين 45 دقيقة')),
      ),
    ));
    expect(find.text('التمرين ${lri}45$pdi دقيقة'), findsOneWidget);
    // A pure Latin string keeps its own left-to-right layout instead.
    await tester.pumpWidget(const MaterialApp(
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(body: ScriptText('45 min • 4 exercises')),
      ),
    ));
    expect(find.text('45 min • 4 exercises'), findsOneWidget);
  });
}
