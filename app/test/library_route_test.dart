import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/ui/navigation/app_routes.dart';
import 'package:gym_app/core/ui/theme/app_theme.dart';
import 'package:gym_app/features/catalogue/presentation/screens/all_exercises_screen.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

void main() {
  testWidgets('the library has a route and it opens the library',
      (tester) async {
    expect(AppRoutes.map.containsKey(AppRoutes.library), isTrue,
        reason: 'a screen with no route cannot be reached');
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.dark,
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      onGenerateRoute: AppRoutes.onGenerateRoute,
      initialRoute: AppRoutes.library,
    ));
    await tester.pump();
    expect(find.byType(AllExercisesScreen), findsOneWidget);
  });
}
