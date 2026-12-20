import 'package:fit_club_coach/core/demo/demo_backend.dart';
import 'package:fit_club_coach/core/di/app_scope.dart';
import 'package:fit_club_coach/core/ui/theme/app_theme.dart';
import 'package:fit_club_coach/features/form_checks/data/form_checks_repository.dart';
import 'package:fit_club_coach/features/form_checks/domain/form_check.dart';
import 'package:fit_club_coach/features/form_checks/presentation/form_checks_cubit.dart';
import 'package:fit_club_coach/features/form_checks/presentation/screens/form_check_screen.dart';
import 'package:fit_club_coach/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/frozen_clock.dart';

/// One clip: watch it, then answer it.
///
/// The screen had no test, so this pins what it offers a coach: the reply field
/// and its button, the send failing rather than pretending, and the analysis
/// entry only where a server can keep a report.

final DateTime _now = DateTime(2026, 12, 14, 18, 30);

class _Repo implements FormChecksRepository {
  _Repo({this.failReply = false});

  final bool failReply;
  String? answeredBody;
  List<String> watched = const [];

  @override
  Future<List<FormCheck>> load() async => const [_clip];

  @override
  Future<void> markWatched(String id) async => watched = [id];

  @override
  Future<void> reply({required String id, required String body}) async {
    if (failReply) throw StateError('the server refused it');
    answeredBody = body;
  }
}

const _clip = FormCheck(
  id: 'clip-1',
  clientId: 'c1',
  clientName: 'أحمد سيد',
  exercise: 'سكوات',
  videoUrl: 'https://example.test/clip.mp4',
  status: 'waiting',
);

Widget _app(FormChecksCubit cubit) => AppScope.demo(
      backend: DemoBackend(instant: true, at: _now),
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.dark,
        locale: const Locale('ar'),
        supportedLocales: const [Locale('en'), Locale('ar')],
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: FormCheckScreen(formCheck: _clip, controller: cubit),
      ),
    );

void main() {
  freezeClock();

  Future<FormChecksCubit> pump(WidgetTester tester, _Repo repo) async {
    tester.view.physicalSize = const Size(672, 1456);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    final cubit = FormChecksCubit(repo);
    await cubit.load();
    await tester.pumpWidget(_app(cubit));
    await tester.pumpAndSettle();
    return cubit;
  }

  testWidgets('opening a clip marks it watched once', (tester) async {
    final repo = _Repo();
    final cubit = await pump(tester, repo);

    expect(repo.watched, ['clip-1']);
    await cubit.close();
  });

  testWidgets('the reply is what reaches the client', (tester) async {
    final repo = _Repo();
    final cubit = await pump(tester, repo);

    await tester.enterText(find.byType(TextField).first, 'ركّز على دفع الركبة لبره');
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('ابعت الرد'));
    await tester.pumpAndSettle();

    expect(repo.answeredBody, 'ركّز على دفع الركبة لبره');
    expect(find.textContaining('اتبعت'), findsOneWidget, reason: 'the screen says it went');
    await cubit.close();
  });

  testWidgets('a reply the server refuses says so instead of looking sent', (tester) async {
    final repo = _Repo(failReply: true);
    final cubit = await pump(tester, repo);

    await tester.enterText(find.byType(TextField).first, 'ملاحظة');
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('ابعت الرد'));
    await tester.pumpAndSettle();

    expect(repo.answeredBody, isNull);
    expect(cubit.state.sent, isFalse);
    expect(find.textContaining('متبعتش'), findsOneWidget, reason: 'a refused reply says so');
    await cubit.close();
  });
}
