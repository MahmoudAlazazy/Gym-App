import 'package:fit_club_coach/core/error/app_exception.dart';
import 'package:fit_club_coach/core/ui/theme/app_theme.dart';
import 'package:fit_club_coach/core/ui/widgets/script_text.dart';
import 'package:fit_club_coach/features/auth/data/coach_repository.dart';
import 'package:fit_club_coach/features/auth/domain/coach_profile.dart';
import 'package:fit_club_coach/features/auth/presentation/screens/coach_reset_password_screen.dart';
import 'package:fit_club_coach/features/auth/presentation/session_cubit.dart';
import 'package:fit_club_coach/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// The reset screen says what actually went wrong.
///
/// `verifyResetCode` and `resetPassword` caught every error and answered
/// `false`, so the screen told a coach whose connection had dropped that his
/// code was wrong. A refused code still says that; a server that could not be
/// reached says so.
class _Repo implements CoachRepository {
  _Repo({this.verifyError, this.saveError});

  final Object? verifyError;
  final Object? saveError;

  @override
  Future<void> forgotPassword(String email) async {}

  @override
  Future<void> verifyResetCode({required String email, required String code}) async {
    if (verifyError != null) throw verifyError!;
  }

  @override
  Future<void> resetPassword(
      {required String email, required String code, required String newPassword}) async {
    if (saveError != null) throw saveError!;
  }

  @override
  Future<CoachProfile?> loadSignedIn() async => null;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// `ScriptText` wraps each full stop in a directional isolate, so an Arabic
/// sentence is matched by what it says, not character for character.
bool _shows(WidgetTester tester, String part) => tester
    .widgetList<ScriptText>(find.byType(ScriptText))
    .any((t) => t.text.contains(part));

void main() {
  Future<void> open(WidgetTester tester, SessionCubit session) async {
    tester.view.physicalSize = const Size(672, 1456);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      locale: const Locale('ar'),
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: CoachResetPasswordScreen(
          session: session, handoff: const Duration(milliseconds: 10)),
    ));
    await tester.pumpAndSettle();
    // The address step, then the code step.
    await tester.enterText(find.byType(TextField).first, 'coach@fit.club');
    await tester.tap(find.text('ابعت الكود'));
    await tester.pumpAndSettle();
  }

  testWidgets('a dead connection is not a wrong code', (tester) async {
    final session = SessionCubit(
        _Repo(verifyError: const AppException('down', code: 'network')));
    await open(tester, session);

    await tester.enterText(find.byType(TextField).last, '123456');
    await tester.tap(find.text('متابعة'));
    await tester.pumpAndSettle();

    expect(_shows(tester, 'مفيش اتصال'), isTrue);
    expect(_shows(tester, 'الكود غلط'), isFalse);
    await session.close();
  });

  testWidgets('a refused code still says the code is wrong', (tester) async {
    final session = SessionCubit(
        _Repo(verifyError: const AppException('no', code: 'invalid_code')));
    await open(tester, session);

    await tester.enterText(find.byType(TextField).last, '123456');
    await tester.tap(find.text('متابعة'));
    await tester.pumpAndSettle();

    expect(_shows(tester, 'الكود غلط'), isTrue);
    await session.close();
  });

  testWidgets('a timeout on the new password says the server was slow',
      (tester) async {
    final session = SessionCubit(
        _Repo(saveError: const AppException('slow', code: 'timeout')));
    await open(tester, session);

    await tester.enterText(find.byType(TextField).last, '123456');
    await tester.tap(find.text('متابعة'));
    await tester.pumpAndSettle();

    // The password step, then the save.
    final fields = find.byType(TextField);
    await tester.enterText(fields.at(fields.evaluate().length - 2), 'secret123');
    await tester.enterText(fields.at(fields.evaluate().length - 1), 'secret123');
    await tester.tap(find.text('احفظ كلمة السر'));
    await tester.pumpAndSettle();

    expect(_shows(tester, 'السيرفر اتأخر'), isTrue);
    expect(_shows(tester, 'الكود غلط'), isFalse);
    await session.close();
  });
}
