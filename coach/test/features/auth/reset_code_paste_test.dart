// The six digits, as they arrive from a mail app.
//
// The coach app's reset step has to behave like the client app's: a code copied
// out of Gmail with a space or a dash still works, and a code already on the
// clipboard is offered instead of retyped. The demo server only accepts the
// right six digits, so a code that reaches it with a space in it fails the test.
import 'package:fit_club_coach/core/demo/demo_backend.dart';
import 'package:fit_club_coach/core/ui/theme/app_theme.dart';
import 'package:fit_club_coach/features/auth/domain/reset_code.dart';
import 'package:fit_club_coach/features/auth/presentation/screens/coach_reset_password_screen.dart';
import 'package:fit_club_coach/features/auth/presentation/session_cubit.dart';
import 'package:fit_club_coach/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/frozen_clock.dart';

/// The demo server, with the code it was handed written down, so a test can see
/// exactly what the screen sent.
class _Recording extends DemoBackend {
  _Recording() : super(instant: true);

  final List<String> codes = <String>[];

  @override
  Future<void> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  }) async {
    codes.add(code);
    return super.resetPassword(
        email: email, code: code, newPassword: newPassword);
  }
}

Future<void> _pump(WidgetTester tester, Widget screen) async {
  await tester.pumpWidget(MaterialApp(
    theme: AppTheme.dark,
    supportedLocales: const [Locale('en'), Locale('ar')],
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    home: screen,
  ));
  await tester.pumpAndSettle();
}

void main() {
  freezeClock();
  test('a pasted code keeps its digits and drops the rest', () {
    expect(normalizeResetCode('123456'), '123456');
    expect(normalizeResetCode('123 456'), '123456');
    expect(normalizeResetCode('123-456'), '123456');
    expect(normalizeResetCode('123\u00a0456'), '123456');
    expect(normalizeResetCode('1234567890'), '123456');
    expect(normalizeResetCode('nothing'), '');
  });

  testWidgets('a code pasted with a space completes the reset', (tester) async {
    final server = _Recording();
    final session = SessionCubit(server);
    await _pump(
        tester,
        CoachResetPasswordScreen(
            session: session, handoff: Duration.zero));

    await tester.enterText(
        find.byType(TextField).first, 'coach@fitclub.app');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Send the code'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).at(0), '123 456');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'secret12');
    await tester.enterText(fields.at(1), 'secret12');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save the password').first);
    await tester.pumpAndSettle();

    expect(server.codes, ['123456'],
        reason: 'the space is gone before the server sees the code');
  });

  testWidgets('a code on the clipboard is offered and fills the field',
      (tester) async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.getData') {
        return <String, dynamic>{'text': '123-456'};
      }
      return null;
    });
    addTearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null);
    });

    final session = SessionCubit(_Recording());
    await _pump(
        tester,
        CoachResetPasswordScreen(
            session: session, handoff: Duration.zero));

    await tester.enterText(
        find.byType(TextField).first, 'coach@fitclub.app');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Send the code'));
    await tester.pumpAndSettle();

    expect(find.text('Paste the code'), findsOneWidget,
        reason: 'the clipboard code is offered on the code step');
    await tester.tap(find.text('Paste the code'));
    await tester.pumpAndSettle();

    final codeField = tester.widget<TextField>(find.byType(TextField).at(0));
    expect(codeField.controller?.text, '123456');
  });
}
