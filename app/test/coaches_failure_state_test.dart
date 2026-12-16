import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/error/app_exception.dart';
import 'package:gym_app/core/ui/theme/app_theme.dart';
import 'package:gym_app/features/coaches/domain/entities/coach.dart';
import 'package:gym_app/features/coaches/domain/repositories/coach_directory_repository.dart';
import 'package:gym_app/features/coaches/domain/usecases/load_coaches.dart';
import 'package:gym_app/features/coaches/presentation/coaches_controller.dart';
import 'package:gym_app/features/coaches/presentation/screens/coaches_screen.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

/// "No coach matches that." is what a real empty answer says. A read that never
/// arrived must never say it: he read that line as his data disappearing.
class _Repo implements CoachDirectoryRepository {
  _Repo(this.answer);

  /// One entry per call: an exception to throw, or a list to return.
  final List<Object> answer;
  int calls = 0;

  @override
  Future<List<Coach>> listed(
      {String? query, String? specialty, int limit = 50}) async {
    final step = answer[calls.clamp(0, answer.length - 1)];
    calls++;
    if (step is Object && step is! List<Coach>) throw step;
    return step as List<Coach>;
  }

  @override
  Future<Coach?> byId(String id) async => null;
}

const _coach = Coach(
    id: 'coach-1',
    displayName: 'Ahmed Shawky',
    headline: 'Strength & Muscle',
    specialty: 'Strength',
    yearsExperience: 8,
    rating: 4.9,
    reviewsCount: 128,
    clientsCount: 42,
    priceMinor: 150000);

Future<void> pump(WidgetTester tester, CoachesController controller) async {
  await tester.pumpWidget(MaterialApp(
    theme: AppTheme.dark,
    locale: const Locale('ar'),
    supportedLocales: const [Locale('en'), Locale('ar')],
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    home: CoachesScreen(controller: controller),
  ));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('a failed read shows the retry, never the empty line',
      (tester) async {
    final repo = _Repo([const AppException('slow', code: 'timeout')]);
    await pump(tester, CoachesController(LoadCoaches(repo)));

    final l = AppLocalizations.of(tester.element(find.byType(CoachesScreen)));
    expect(find.text(l.coachesEmpty), findsNothing);
    expect(find.text(l.loadSlowTitle), findsOneWidget);
    expect(find.text(l.retry), findsOneWidget);
  });

  testWidgets('the retry brings the coaches back', (tester) async {
    final repo = _Repo([
      const AppException('slow', code: 'timeout'),
      const [_coach],
    ]);
    await pump(tester, CoachesController(LoadCoaches(repo)));

    final l = AppLocalizations.of(tester.element(find.byType(CoachesScreen)));
    await tester.tap(find.text(l.retry));
    await tester.pumpAndSettle();

    expect(find.text('Ahmed Shawky'), findsOneWidget);
    expect(find.text(l.loadSlowTitle), findsNothing);
  });

  testWidgets('a real empty answer still says it is empty', (tester) async {
    final repo = _Repo([const <Coach>[]]);
    await pump(tester, CoachesController(LoadCoaches(repo)));

    final l = AppLocalizations.of(tester.element(find.byType(CoachesScreen)));
    expect(find.text(l.coachesEmpty), findsOneWidget);
    expect(find.text(l.retry), findsNothing);
  });
}
