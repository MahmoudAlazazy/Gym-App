import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/ui/theme/app_theme.dart';
import 'package:gym_app/core/ui/widgets/primary_button.dart';
import 'package:gym_app/features/coaches/presentation/screens/coach_profile_screen.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

/// The subscribe button sits on the glass edge on a phone with a home
/// indicator, so its bottom gap is measured against a real inset rather than
/// eyeballed in a golden that has none.
void main() {
  testWidgets('the subscribe button clears the home indicator', (tester) async {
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

    final button = tester.getRect(find.byType(PrimaryButton));
    final gap = 800 - button.bottom; // logical height
    expect(gap, greaterThanOrEqualTo(34),
        reason: 'the button must clear a 34pt home indicator, gap was $gap');
  });
}
