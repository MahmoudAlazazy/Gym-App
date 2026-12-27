import 'package:fit_club_coach/core/demo/demo_backend.dart';
import 'package:fit_club_coach/core/di/app_scope.dart';
import 'package:fit_club_coach/core/ui/theme/app_theme.dart';
import 'package:fit_club_coach/features/chat/presentation/screens/chat_thread_screen.dart';
import 'package:fit_club_coach/features/clients/presentation/screens/client_detail_screen.dart';
import 'package:fit_club_coach/features/form_checks/data/form_checks_repository.dart';
import 'package:fit_club_coach/features/form_checks/domain/form_check.dart';
import 'package:fit_club_coach/features/form_checks/presentation/screens/form_checks_screen.dart';
import 'package:fit_club_coach/features/programs/presentation/screens/program_detail_screen.dart';
import 'package:fit_club_coach/features/programs/presentation/screens/program_plans_screen.dart';
import 'package:fit_club_coach/features/programs/presentation/screens/programs_screen.dart';
import 'package:fit_club_coach/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/frozen_clock.dart';

/// Every screen the app opens with nothing handed to it.
///
/// The screens that take a controller are the ones the tests draw, because a
/// test can hand one over. The screens the app pushes **bare** are the ones
/// nothing opened the way a coach opens them: they find their cubits in the
/// scope themselves, and that is a path only a test like this one runs. Two
/// membership screens threw on it (they looked the scope up in `initState`).
/// The clips a live scope would hand the screen.
class _Clips implements FormChecksRepository {
  int loads = 0;

  @override
  Future<List<FormCheck>> load() async {
    loads++;
    return const [];
  }

  @override
  Future<void> markWatched(String id) async {}

  @override
  Future<void> reply({required String id, required String body}) async {}
}

void main() {
  freezeClock();

  Future<void> open(WidgetTester tester, Widget screen) async {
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
        home: screen,
      ),
    ));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  }

  testWidgets('form checks, from the profile entry', (tester) async {
    await open(tester, const FormChecksScreen());
  });

  testWidgets('form checks reads its clips through the scope', (tester) async {
    final clips = _Clips();
    final backend = DemoBackend(instant: true);
    tester.view.physicalSize = const Size(672, 1456);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(AppScope(
      coach: backend,
      application: backend,
      clients: backend,
      programs: backend,
      sessions: backend,
      assignments: backend,
      meals: backend,
      barcode: backend,
      chat: backend,
      formChecks: clips,
      demo: true,
      child: const MaterialApp(
        locale: Locale('ar'),
        supportedLocales: [Locale('en'), Locale('ar')],
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: FormChecksScreen(),
      ),
    ));
    await tester.pumpAndSettle();

    expect(clips.loads, 1, reason: 'the screen builds its cubit from the scope');
    expect(tester.takeException(), isNull);
  });

  testWidgets('the plan cards, from the dashboard shortcut', (tester) async {
    await open(tester, const ProgramPlansScreen());
  });

  testWidgets('the programs screen, opened on its plan tab', (tester) async {
    await open(tester, const ProgramsScreen(initialIndex: 1));
  });

  testWidgets('a program, from a plan card', (tester) async {
    await open(tester, const ProgramDetailScreen(programId: 'prog-1'));
  });

  testWidgets('a client, from the clients list', (tester) async {
    await open(tester, const ClientDetailScreen(clientId: 'client-1'));
  });

  testWidgets('a thread, from the inbox', (tester) async {
    await open(tester,
        const ChatThreadScreen(clientId: 'client-1', clientName: 'أحمد سيد'));
  });
}
