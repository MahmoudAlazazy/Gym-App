import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/ui/theme/app_theme.dart';
import 'package:gym_app/features/coaches/presentation/screens/coach_profile_screen.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

/// The coach page ends on its last membership row, so the bottom of the scroll
/// is measured against a real inset rather than eyeballed in a golden that has
/// none: the last row must be able to clear a home indicator.
void main() {
  testWidgets('the last membership row clears the home indicator',
      (tester) async {
    tester.view.physicalSize = const Size(672, 1600);
    tester.view.devicePixelRatio = 2.0;
    tester.view.padding = const FakeViewPadding(bottom: 68); // 34pt
    addTearDown(tester.view.reset);

    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.dark,
      locale: const Locale('ar'),
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: const CoachProfileScreen(name: 'أحمد خالد'),
    ));
    await tester.pump();

    final scroll = tester.widget<SingleChildScrollView>(
        find.byType(SingleChildScrollView).first);
    final padding = scroll.padding! as EdgeInsets;
    expect(padding.bottom, greaterThanOrEqualTo(34),
        reason: 'the page must leave room for a 34pt home indicator, '
            'bottom padding was ${padding.bottom}');
  });
}
