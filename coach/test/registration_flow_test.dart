import 'package:fit_club_coach/core/demo/demo_backend.dart';
import 'package:fit_club_coach/core/ui/theme/app_theme.dart';
import 'package:fit_club_coach/features/coach_onboarding/data/coach_application_repository.dart';
import 'package:fit_club_coach/features/coach_onboarding/domain/entities/coach_application.dart';
import 'package:fit_club_coach/features/coach_onboarding/presentation/coach_application_flow.dart';
import 'package:fit_club_coach/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'support/frozen_clock.dart';

/// Registration lives in the coach app now, so these pin where it opens and what
/// it writes: the same coach_applications row, and never a status of its own.
class _Backend extends DemoBackend {
  _Backend({required this.signedIn}) : super(instant: true);

  final bool signedIn;

  @override
  bool get hasSession => signedIn;
}

Widget _app(CoachApplicationRepository repository) => MaterialApp(
      theme: AppTheme.dark,
      locale: const Locale('en'),
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: CoachApplicationFlow(repository: repository),
    );

void main() {
  freezeClock();
  testWidgets('with an account, registration opens on the first step', (tester) async {
    tester.view.physicalSize = const Size(672, 1456);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_app(_Backend(signedIn: true)));
    await tester.pumpAndSettle();

    expect(find.text('Coach Registration'), findsOneWidget);
    expect(find.text('Personal Info'), findsOneWidget);
    expect(find.text('Create your coach account'), findsNothing);
  });

  testWidgets('with no account, it makes one first', (tester) async {
    tester.view.physicalSize = const Size(672, 1456);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_app(_Backend(signedIn: false)));
    await tester.pumpAndSettle();

    expect(find.text('Create your coach account'), findsOneWidget);
    expect(find.text('Coach Registration'), findsNothing);
  });

  test('the row the app writes carries no status of its own', () {
    // The database decides the status; the app may only ever ask for pending.
    const application = CoachApplication(
      fullName: 'محمود',
      email: 'a@b.c',
      phone: '01000000000',
      specialities: ['Strength'],
      yearsExperience: 4,
      bio: 'مدرب',
      verificationPath: 'u/1.jpg',
    );
    expect(application.status, CoachApplicationStatus.draft);
  });
}
