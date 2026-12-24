// The golden images in this file were made on a developer machine: the
// rasterised text and the Material icons differ between platforms and Flutter
// versions, so a Linux runner compares them against pixels they will never
// match. The tag keeps them out of the CI run, which is about the code, and
// leaves them runnable here with `flutter test`.
@Tags(['golden'])
library;

// The status bar proof: every plate here is rendered at a real phone size with
// a real top inset, and the inset is tinted so the eye can see whether a control
// sits inside it. A widget test with no inset can never show this bug.
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/ui/theme/app_theme.dart';
import 'package:gym_app/features/auth/presentation/screens/auth_screen.dart';
import 'package:gym_app/features/coaches/presentation/screens/coach_profile_screen.dart';
import 'package:gym_app/features/home/presentation/screens/home_screen.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';
import 'support/images.dart';

const double _top = 47; // iPhone 14 class status bar
const double _bottom = 34; // home indicator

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
  final iconFile = File(
      '/tmp/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  if (iconFile.existsSync()) {
    final bytes = await iconFile.readAsBytes();
    final iconLoader = FontLoader('MaterialIcons')
      ..addFont(Future.value(ByteData.view(bytes.buffer)));
    await iconLoader.load();
  }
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
}

/// The status bar strip, tinted, so a control drawn inside it is obvious.
class _InsetProof extends StatelessWidget {
  const _InsetProof({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        child,
        Positioned(
          left: 0,
          right: 0,
          top: 0,
          height: _top,
          child: IgnorePointer(
            child: Container(
              color: const Color(0x44FF1744),
              alignment: Alignment.center,
              child: const Text('status bar 47',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      decoration: TextDecoration.none,
                      decorationColor: Colors.transparent,
                      fontFamily: 'Inter',
                      fontSize: 9,
                      color: Color(0xFFFF8A9B),
                      letterSpacing: 0.4)),
            ),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          height: _bottom,
          child: IgnorePointer(
            child: Container(color: const Color(0x3300E5FF)),
          ),
        ),
      ],
    );
  }
}

void main() {
  setUpAll(_loadFonts);

  Future<void> shoot(WidgetTester tester, String name, Widget screen,
      {bool tapSignIn = false}) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          padding: const EdgeInsets.only(top: _top, bottom: _bottom),
        ),
        child: _InsetProof(child: child!),
      ),
      theme: AppTheme.dark,
      locale: const Locale('en'),
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: screen,
    ));

    await decodeImages(tester);
    await tester.pump(const Duration(milliseconds: 300));
    if (tapSignIn) {
      await tester.tap(find.text('Sign in').last);
      await tester.pumpAndSettle();
    }
    await expectLater(
        find.byType(MaterialApp), matchesGoldenFile('goldens/$name.png'));
  }

  testWidgets('auth, create account, safe area',
      (t) => shoot(t, 'safe-auth-register', const AuthScreen()));

  testWidgets('auth, sign in, safe area', (tester) async {
    await shoot(tester, 'safe-auth-signin', const AuthScreen(),
        tapSignIn: true);
  });

  testWidgets(
      'home, safe area', (t) => shoot(t, 'safe-home', const HomeScreen()));

  testWidgets('coach profile, safe area',
      (t) => shoot(t, 'safe-coach-profile', const CoachProfileScreen()));
}
