import 'package:fit_club_coach/core/demo/demo_backend.dart';
import 'package:fit_club_coach/core/ui/theme/app_theme.dart';
import 'package:fit_club_coach/features/auth/presentation/screens/coach_reset_password_screen.dart';
import 'package:fit_club_coach/features/auth/presentation/screens/sign_in_screen.dart';
import 'package:fit_club_coach/features/auth/presentation/session_cubit.dart';
import 'package:fit_club_coach/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/frozen_clock.dart';
import '../support/material_icon_font.dart';

/// The coach sign-in with the forgot link, and the coach reset screen, at a real
/// phone size with real insets: 390 x 844 logical at 3x, 47pt status bar, 34pt
/// home indicator.
const _size = Size(390, 844);
const _top = 47.0;
const _bottom = 34.0;
const _dpr = 3.0;

Future<void> _loadFonts() async {
  Future<void> load(String family, List<String> assets) async {
    final loader = FontLoader(family);
    for (final asset in assets) {
      loader.addFont(rootBundle.load(asset));
    }
    await loader.load();
  }

  await load('Inter', [
    'assets/fonts/Inter-400.ttf',
    'assets/fonts/Inter-500.ttf',
    'assets/fonts/Inter-600.ttf',
    'assets/fonts/Inter-700.ttf',
  ]);
  await load('Cairo', [
    'assets/fonts/Cairo-400.ttf',
    'assets/fonts/Cairo-600.ttf',
    'assets/fonts/Cairo-700.ttf',
  ]);
  await load('BarlowCondensed', [
    'assets/fonts/BarlowCondensed-700.ttf',
    'assets/fonts/BarlowCondensed-800.ttf',
    'assets/fonts/BarlowCondensed-700-italic.ttf',
    'assets/fonts/BarlowCondensed-800-italic.ttf',
  ]);
  final iconFile = materialIconFont();
  if (iconFile != null) {
    final bytes = await iconFile.readAsBytes();
    final loader = FontLoader('MaterialIcons')
      ..addFont(Future.value(ByteData.view(bytes.buffer)));
    await loader.load();
  }
}

void main() {
  freezeClock();
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await _loadFonts();
  });

  Future<void> shoot(WidgetTester tester, String name, Widget screen,
      {Locale locale = const Locale('en')}) async {
    tester.view.physicalSize = Size(_size.width * _dpr, _size.height * _dpr);
    tester.view.devicePixelRatio = _dpr;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.dark,
        locale: locale,
        supportedLocales: const [Locale('en'), Locale('ar')],
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            padding: const EdgeInsets.only(top: _top, bottom: _bottom),
            viewPadding: const EdgeInsets.only(top: _top, bottom: _bottom),
          ),
          child: child!,
        ),
        home: screen,
      ),
    );
    await tester.runAsync(() async {
      for (final element in find.byType(Image).evaluate()) {
        final widget = element.widget as Image;
        await precacheImage(widget.image, element);
      }
    });
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('deck/$name.png'));
  }

  testWidgets('coach sign in, English', (tester) async {
    await shoot(tester, 'coach-01-sign-in-en',
        SignInScreen(session: SessionCubit(DemoBackend(instant: true))));
  });

  testWidgets('coach sign in, Arabic', (tester) async {
    await shoot(tester, 'coach-02-sign-in-ar',
        SignInScreen(session: SessionCubit(DemoBackend(instant: true))),
        locale: const Locale('ar'));
  });

  testWidgets('coach reset, empty', (tester) async {
    await shoot(tester, 'coach-03-reset-empty',
        CoachResetPasswordScreen(session: SessionCubit(DemoBackend(instant: true))));
  });
}
