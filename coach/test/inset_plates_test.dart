@Tags(['golden'])
library;

import 'package:fit_club_coach/core/demo/demo_backend.dart';
import 'package:fit_club_coach/core/di/app_scope.dart';
import 'package:fit_club_coach/core/ui/theme/app_theme.dart';
import 'package:fit_club_coach/features/auth/presentation/screens/sign_in_screen.dart';
import 'package:fit_club_coach/features/auth/presentation/session_cubit.dart';
import 'package:fit_club_coach/features/coach_onboarding/presentation/screens/become_coach_screen.dart';
import 'package:fit_club_coach/features/coach_onboarding/presentation/screens/coach_registration_screen.dart';
import 'package:fit_club_coach/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/frozen_clock.dart';
import 'support/material_icon_font.dart';

/// The auth screens at a real phone size with the insets a real phone reports:
/// 390 x 844 logical, a 47pt status bar and a 34pt home indicator. These are the
/// plates that show whether a control is drawn under the system bars.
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

  Future<void> shoot(WidgetTester tester, String name, Widget screen) async {
    tester.view.physicalSize = Size(_size.width * _dpr, _size.height * _dpr);
    tester.view.devicePixelRatio = _dpr;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      AppScope.demo(
        backend: DemoBackend(instant: true),
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.dark,
          locale: const Locale('en'),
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
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('deck/insets/$name.png'));
  }

  testWidgets('inset sign in', (tester) async {
    final session = SessionCubit(DemoBackend(instant: true));
    await shoot(tester, 'inset-01-sign-in', SignInScreen(session: session));
  });

  testWidgets('inset become a coach', (tester) async {
    await shoot(tester, 'inset-02-become-coach', const BecomeCoachScreen());
  });

  testWidgets('inset registration step 1', (tester) async {
    await shoot(tester, 'inset-03-registration-step1',
        const CoachRegistrationScreen(initialStep: 0));
  });

  testWidgets('inset registration step 3', (tester) async {
    await shoot(tester, 'inset-04-registration-step3',
        const CoachRegistrationScreen(initialStep: 2));
  });
}
