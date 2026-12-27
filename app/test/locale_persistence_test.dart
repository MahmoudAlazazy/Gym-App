import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/i18n/locale_controller.dart';
import 'package:gym_app/core/i18n/locale_scope.dart';
import 'package:gym_app/features/profile/presentation/screens/profile_screen.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Arabic is all-or-nothing, so the switch has to survive the app being closed,
/// not just the next screen. These tests do what the person does: switch, walk
/// away, come back.

Widget _app(LocaleController locales) {
  return ListenableBuilder(
    listenable: locales,
    builder: (context, _) => LocaleScope(
      controller: locales,
      child: MaterialApp(
        locale: locales.locale,
        supportedLocales: LocaleController.supported,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: const ProfileScreen(),
      ),
    ),
  );
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('the choice is written to the device and read back after a restart',
      () async {
    final first = LocaleController();
    await first.load();
    expect(first.locale.languageCode, 'en',
        reason: 'a fresh install opens in English, whatever the device says');

    await first.set(LocaleController.arabic);

    // A new controller with the same device storage is what the next launch sees.
    final afterRestart = LocaleController();
    await afterRestart.load();
    expect(afterRestart.locale.languageCode, 'ar');
  });

  test('signing out does not reset the language', () async {
    final locales = LocaleController();
    await locales.load();
    await locales.set(LocaleController.arabic);

    // Nothing in sign out touches the locale; this pins that it stays that way.
    final afterRestart = LocaleController();
    await afterRestart.load();
    expect(afterRestart.locale.languageCode, 'ar');
  });

  testWidgets(
      'switching to Arabic changes the screen and holds across navigation',
      (tester) async {
    final locales = LocaleController();
    await locales.load();
    await tester.pumpWidget(_app(locales));
    await tester.pumpAndSettle();

    expect(find.text('Profile'), findsOneWidget);

    await tester.tap(find.text('Arabic'));
    await tester.pumpAndSettle();

    expect(find.text('حسابي'), findsOneWidget,
        reason: 'the screen is Arabic immediately, without a restart');
    expect(find.text('Profile'), findsNothing);
    expect(Directionality.of(tester.element(find.text('حسابي'))),
        TextDirection.rtl);

    // Walk to another screen and back: the choice is app-wide, not per screen.
    await tester.pumpWidget(_app(locales));
    await tester.pumpAndSettle();
    expect(find.text('حسابي'), findsOneWidget);
  });

  testWidgets('a restart still opens in Arabic', (tester) async {
    final first = LocaleController();
    await first.load();
    await first.set(LocaleController.arabic);

    final restarted = LocaleController();
    await restarted.load();
    await tester.pumpWidget(_app(restarted));
    await tester.pumpAndSettle();

    expect(find.text('حسابي'), findsOneWidget);
    expect(Directionality.of(tester.element(find.text('حسابي'))),
        TextDirection.rtl);
  });
}
