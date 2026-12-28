import 'package:fit_club_coach/core/ui/theme/app_theme.dart';
import 'package:fit_club_coach/features/clients/domain/client_detail.dart';
import 'package:fit_club_coach/features/clients/presentation/widgets/client_detail_cards.dart';
import 'package:fit_club_coach/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// The meal row carries two targets: the photo opens the photo, and everything
/// else on the row opens the check-in. Neither may swallow the other.
void main() {
  final meals = [
    MealCheckIn(
      id: 'm1',
      mealType: 'lunch',
      takenAt: DateTime(2026, 12, 14, 13, 10),
      calories: 620,
    ),
  ];

  Future<int Function()> pump(WidgetTester tester, Locale locale) async {
    var opened = 0;
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.dark,
        locale: locale,
        supportedLocales: const [Locale('en'), Locale('ar')],
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: Scaffold(
          body: Builder(
            builder: (context) => Padding(
              padding: const EdgeInsets.all(16),
              child: clientMealsSection(
                context: context,
                l: AppLocalizations.of(context)!,
                meals: meals,
                onViewAll: () {},
                onOpenMeal: (_) => opened++,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return () => opened;
  }

  for (final locale in const [Locale('en'), Locale('ar')]) {
    testWidgets(
        'the photo opens the viewer and the row opens the check-in ($locale)',
        (tester) async {
      final opened = await pump(tester, locale);

      final thumb = find.byWidgetPredicate(
          (w) => w is SizedBox && w.width == 76 && w.height == 76);
      expect(thumb, findsOneWidget);

      await tester.tap(thumb);
      await tester.pumpAndSettle();

      // The viewer is on screen with a way out of it, and the row underneath
      // was not touched.
      expect(find.byIcon(Icons.close_rounded), findsOneWidget);
      expect(opened(), 0);

      await tester.tap(find.byIcon(Icons.close_rounded));
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.close_rounded), findsNothing);

      // Anywhere else on the row still opens the check-in.
      await tester.tap(find.byType(InkWell).last);
      await tester.pumpAndSettle();
      expect(opened(), 1);
    });
  }
}
