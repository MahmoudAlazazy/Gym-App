import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/features/home/presentation/widgets/water_tracker.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

void main() {
  testWidgets('which cup is which index, in Arabic', (tester) async {
    final tapped = <int>[];
    await tester.pumpWidget(MaterialApp(
      locale: const Locale('ar'),
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: Scaffold(
          body: WaterTracker(filled: 0, goal: 8, onTap: tapped.add)),
    ));
    await tester.pumpAndSettle();
    final cups = find.byType(WaterCup);
    expect(cups, findsNWidgets(8));
    // The cup the count starts from is the rightmost one in an Arabic page, and
    // it carries index 0: the water fills from the right, the way it reads.
    expect(tester.getRect(cups.first).left,
        greaterThan(tester.getRect(cups.last).left));
    await tester.tap(cups.first);
    await tester.pumpAndSettle();
    expect(tapped, [0]);
    await tester.tap(cups.at(2));
    await tester.pumpAndSettle();
    expect(tapped, [0, 2]);
  });
}
