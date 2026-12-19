@Tags(['golden'])
library;

import 'dart:io';

import 'package:fit_club_coach/core/di/app_scope.dart';
import 'package:fit_club_coach/core/ui/theme/app_theme.dart';
import 'package:fit_club_coach/features/auth/presentation/session_controller.dart';
import 'package:fit_club_coach/features/chat/presentation/conversations_cubit.dart';
import 'package:fit_club_coach/features/chat/presentation/chat_thread_cubit.dart';
import 'package:fit_club_coach/features/chat/presentation/screens/chat_thread_screen.dart';
import 'package:fit_club_coach/features/chat/presentation/screens/conversations_screen.dart';
import 'package:fit_club_coach/features/clients/presentation/clients_controller.dart';
import 'package:fit_club_coach/features/clients/presentation/screens/client_detail_screen.dart';
import 'package:fit_club_coach/features/clients/presentation/screens/clients_screen.dart';
import 'package:fit_club_coach/features/home/presentation/home_controller.dart';
import 'package:fit_club_coach/features/home/presentation/screens/home_screen.dart';
import 'package:fit_club_coach/features/meals/presentation/meals_controller.dart';
import 'package:fit_club_coach/features/meals/presentation/screens/meal_library_screen.dart';
import 'package:fit_club_coach/features/programs/presentation/screens/programs_screen.dart';
import 'package:fit_club_coach/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fixtures/seeded_backend.dart';

/// Every coach screen rendered from known rows rather than from the demo list:
/// the numbers on screen are the numbers in the fixture, and each state has its
/// own picture.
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

  // Icons render as empty boxes unless their font is loaded.
  final iconFile = File(
    '${Platform.environment['HOME']}/sdk/flutter/bin/cache/artifacts/material_fonts/'
    'MaterialIcons-Regular.otf',
  );
  if (iconFile.existsSync()) {
    final bytes = await iconFile.readAsBytes();
    final loader = FontLoader('MaterialIcons')
      ..addFont(Future.value(ByteData.view(bytes.buffer)));
    await loader.load();
  }
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await _loadFonts();
  });

  Future<void> shoot(
    WidgetTester tester,
    String name,
    Widget screen, {
    SeededBackend? backend,
  }) async {
    tester.view.physicalSize = const Size(672, 1456);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      AppScope.demo(
        backend: backend ?? SeededBackend(),
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.dark,
          locale: const Locale('ar'),
          supportedLocales: const [Locale('en'), Locale('ar')],
          localizationsDelegates: AppLocalizations.localizationsDelegates,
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
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/$name.png'));
  }

  testWidgets('seeded dashboard', (tester) async {
    final backend = SeededBackend();
    final session = SessionController(backend);
    await session.restore();
    final home = HomeController(clients: backend, assignments: backend, meals: backend);
    await home.load();
    await shoot(
      tester,
      'seeded-home',
      HomeScreen(controller: home, session: session, demo: true),
      backend: backend,
    );
  });

  testWidgets('seeded clients, one with a program and one without', (tester) async {
    final backend = SeededBackend();
    final clients = ClientsController(backend);
    await clients.load();
    await shoot(tester, 'seeded-clients', ClientsScreen(controller: clients, demo: true),
        backend: backend);
  });

  testWidgets('seeded client detail', (tester) async {
    final backend = SeededBackend();
    final detail = ClientDetailController(backend, 'client-a');
    await detail.load();
    await shoot(
      tester,
      'seeded-client-detail',
      ClientDetailScreen(clientId: 'client-a', controller: detail),
      backend: backend,
    );
  });

  testWidgets('seeded client with nothing filled in', (tester) async {
    final backend = SeededBackend();
    final detail = ClientDetailController(backend, 'client-c');
    await detail.load();
    await shoot(
      tester,
      'seeded-client-empty',
      ClientDetailScreen(clientId: 'client-c', controller: detail),
      backend: backend,
    );
  });

  testWidgets('seeded client whose read failed', (tester) async {
    final backend = SeededBackend(failingClientId: 'client-b');
    final detail = ClientDetailController(backend, 'client-b');
    await detail.load();
    await shoot(
      tester,
      'seeded-client-failed',
      ClientDetailScreen(clientId: 'client-b', controller: detail),
      backend: backend,
    );
  });

  testWidgets('seeded programs', (tester) async {
    await shoot(tester, 'seeded-programs', const ProgramsScreen());
  });

  testWidgets('seeded meal library', (tester) async {
    final backend = SeededBackend();
    final meals = MealsController(backend);
    await meals.load();
    await shoot(tester, 'seeded-meals', MealLibraryScreen(controller: meals, demo: true),
        backend: backend);
  });

  testWidgets('seeded conversations', (tester) async {
    final backend = SeededBackend();
    final conversations = ConversationsCubit(backend);
    await conversations.load();
    await shoot(tester, 'seeded-conversations',
        ConversationsScreen(controller: conversations, demo: true),
        backend: backend);
  });

  testWidgets('seeded thread', (tester) async {
    final backend = SeededBackend();
    final thread =
        ChatThreadCubit(backend, clientId: 'client-a', clientName: 'نور الشربيني', clock: () => seedNow);
    await thread.load();
    await shoot(
      tester,
      'seeded-thread',
      ChatThreadScreen(clientId: 'client-a', clientName: 'نور الشربيني', controller: thread),
      backend: backend,
    );
  });
}
