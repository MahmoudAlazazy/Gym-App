import 'package:fit_club_coach/core/demo/demo_backend.dart';
import 'package:fit_club_coach/core/di/app_scope.dart';
import 'package:fit_club_coach/core/ui/theme/app_theme.dart';
import 'package:fit_club_coach/features/auth/presentation/session_cubit.dart';
import 'package:fit_club_coach/features/home/presentation/home_cubit.dart';
import 'package:fit_club_coach/features/home/presentation/screens/home_screen.dart';
import 'package:fit_club_coach/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/frozen_clock.dart';
import 'support/material_icon_font.dart';

/// The same fonts the design goldens load: without Cairo the Arabic greeting
/// comes out as empty boxes, and without BarlowCondensed so does the avatar
/// letter. A missing glyph here is the harness, not the app.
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

/// A fixed moment, so the header's greeting does not depend on the hour.
final DateTime _fixedNow = DateTime(2026, 12, 14, 18, 30);

void main() {
  freezeClock();
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await _loadFonts();
  });

  testWidgets('dashboard failure', (tester) async {
    tester.view.physicalSize = const Size(672, 1456);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    final backend = DemoBackend(instant: true, at: _fixedNow, failReads: true);
    final session = SessionCubit(backend);
    await session.restore();
    final home = HomeCubit(clients: backend, assignments: backend, meals: backend);
    await home.load();
    expect(home.hasFailed, isTrue, reason: 'the fixture fails every read');

    await tester.pumpWidget(
      AppScope.demo(
        backend: backend,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.dark,
          locale: const Locale('ar'),
          supportedLocales: const [Locale('en'), Locale('ar')],
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: HomeScreen(controller: home, session: session),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Decode bundled images before the frame is captured, the way the design
    // goldens do, otherwise an Image.asset comes out as blank space.
    await tester.runAsync(() async {
      for (final element in find.byType(Image).evaluate()) {
        final widget = element.widget as Image;
        await precacheImage(widget.image, element);
      }
    });
    await tester.pumpAndSettle();

    expect(find.byType(HomeScreen), findsOneWidget);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/failure-dashboard.png'));
  });
}
