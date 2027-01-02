import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/ui/theme/app_theme.dart';
import 'package:gym_app/core/ui/widgets/script_text.dart';
import 'package:gym_app/features/catalogue/domain/entities/catalogue_exercise.dart';
import 'package:gym_app/features/catalogue/domain/usecases/browse_catalogue.dart';
import 'package:gym_app/features/catalogue/presentation/screens/exercise_browse_screen.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

/// A catalogue repository that only exists in this test.
class _FakeCatalogue implements BrowseCatalogue {
  _FakeCatalogue();

  int calls = 0;

  @override
  Future<List<CatalogueExercise>> call({
    String query = '',
    String? bodyPart,
    String? equipment,
    String? target,
    int limit = 50,
    int page = 1,
  }) async {
    calls++;
    return const [
      CatalogueExercise(
        id: '0001',
        name: 'barbell bench press',
        bodyPart: 'chest',
        equipment: 'barbell',
        targetMuscle: 'pectorals',
      ),
    ];
  }
}

void main() {
  Widget app(Widget child) => MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.dark,
        locale: const Locale('en'),
        supportedLocales: const [Locale('en'), Locale('ar')],
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: child,
      );

  Finder benchRow() => find.byWidgetPredicate(
        (widget) =>
            widget is ScriptText && widget.text.toLowerCase().contains('bench'),
      );

  testWidgets('the screen loads as soon as it opens, without a keystroke',
      (tester) async {
    final fake = _FakeCatalogue();

    await tester.pumpWidget(app(ExerciseBrowseScreen(browse: fake)));
    await tester.pumpAndSettle();

    expect(fake.calls, 1, reason: 'opening the screen has to ask for the list');
    expect(benchRow(), findsOneWidget);
  });

  testWidgets('with no repository the screen filters what it was given',
      (tester) async {
    await tester.pumpWidget(app(const ExerciseBrowseScreen(
      exercises: [
        CatalogueExercise(
            id: '1', name: 'cable fly', bodyPart: 'chest', equipment: 'cable'),
      ],
    )));
    await tester.pumpAndSettle();

    expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is ScriptText &&
              widget.text.toLowerCase().contains('cable'),
        ),
        findsOneWidget);
  });
}
