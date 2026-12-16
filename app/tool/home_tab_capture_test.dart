// Capture for approval: Home is the first tab in the client's bar, and the
// coaches list sits beside it instead of taking its place.
//
//   flutter test --no-pub tool/home_tab_capture_test.dart --update-goldens
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/ui/navigation/root_shell.dart';
import 'package:gym_app/core/ui/widgets/chat_bubble.dart';
import 'package:gym_app/core/ui/theme/app_theme.dart';
import 'package:gym_app/features/coaches/domain/entities/coach.dart';
import 'package:gym_app/features/coaches/domain/repositories/coach_directory_repository.dart';
import 'package:gym_app/features/coaches/domain/usecases/load_coaches.dart';
import 'package:gym_app/features/coaches/presentation/coaches_controller.dart';
import 'package:gym_app/features/coaches/presentation/screens/coaches_screen.dart';
import 'package:gym_app/features/home/domain/entities/home_overview.dart';
import 'package:gym_app/features/home/domain/repositories/home_repository.dart';
import 'package:gym_app/features/home/domain/usecases/load_home_overview.dart';
import 'package:gym_app/features/home/presentation/home_controller.dart';
import 'package:gym_app/features/home/presentation/screens/home_screen.dart';
import 'package:gym_app/core/ui/navigation/nav_support.dart';
import 'package:gym_app/features/notifications/domain/repositories/notifications_repository.dart';
import 'package:gym_app/features/notifications/presentation/notifications_controller.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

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
  ]);
  final iconFile = File(
      '/tmp/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  if (iconFile.existsSync()) {
    final bytes = await iconFile.readAsBytes();
    final loader = FontLoader('MaterialIcons')
      ..addFont(Future.value(ByteData.view(bytes.buffer)));
    await loader.load();
  }
}

class _Home implements HomeRepository {
  @override
  Future<HomeOverview> load({required DateTime today}) async =>
      const HomeOverview(
        firstName: 'Mahmoud',
        coach: CoachSummary(
            id: 'coach-1', name: 'Ahmed Shawky', headline: 'Strength & Muscle'),
        today: TodayWorkout(
          assignmentId: 'a1',
          workoutId: 'w1',
          title: 'Upper Body — Strength',
          durationMinutes: 60,
          exerciseCount: 6,
        ),
        progress: WeeklyProgress(
            completedDays: 3, targetDays: 4, streakDays: 12, caloriesKcal: 420),
      );
}

class _Directory implements CoachDirectoryRepository {
  static const _coaches = [
    Coach(
        id: 'coach-1',
        displayName: 'Ahmed Shawky',
        headline: 'Strength & Muscle',
        specialty: 'Strength',
        yearsExperience: 8,
        rating: 4.9,
        reviewsCount: 128,
        clientsCount: 42,
        priceMinor: 150000),
    Coach(
        id: 'coach-2',
        displayName: 'Mariam Fouad',
        headline: 'Fat loss & conditioning',
        specialty: 'Conditioning',
        yearsExperience: 5,
        rating: 4.7,
        reviewsCount: 61,
        clientsCount: 23,
        priceMinor: 120000),
  ];

  @override
  Future<List<Coach>> listed(
          {String? query, String? specialty, int limit = 50}) async =>
      _coaches;

  @override
  Future<Coach?> byId(String id) async => _coaches.first;
}

NotificationsController _demoBell() =>
    NotificationsController(repository: _BellRepo());

class _BellRepo implements NotificationsRepository {
  @override
  Future<int?> unreadCount() async => 0;

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    HttpOverrides.global = null;
    await _loadFonts();
  });

  testWidgets('home is the first tab, coaches beside it', (tester) async {
    final home = HomeController(LoadHomeOverview(_Home()));
    await tester.runAsync(home.load);
    final coaches = CoachesController(LoadCoaches(_Directory()));
    await tester.runAsync(coaches.load);

    tester.view.physicalSize = const Size(672, 1456);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    Future<void> shoot(String name, Widget screen, String locale) async {
      await tester.pumpWidget(MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.dark,
        locale: Locale(locale),
        supportedLocales: const [Locale('en'), Locale('ar')],
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: KeyedSubtree(key: ValueKey('$name-$locale'), child: screen),
      ));
      await tester.pumpAndSettle();
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 400)));
      await tester.pumpAndSettle();
      await expectLater(find.byType(MaterialApp),
          matchesGoldenFile('goldens/$name-$locale.png'));
    }

    // The bar the shell builds, with the real tab order and labels.
    Widget shell(BuildContext context, AppLocalizations l) => RootShell(
          floatingAction: ChatBubble(onTap: () {}),
          // The shell opens on Home, which is the second tab now.
          initialIndex: 1,
          tabs: clientTabs(
            l: l,
            // The real Home tab, so the capture shows what the bar draws now
            // that the workout-home page is gone.
            home: clientHomeTab(context,
                controller: home, bell: _demoBell()),
            coaches: CoachesScreen(controller: coaches),
            plan: const SizedBox.shrink(),
            progress: const SizedBox.shrink(),
            library: const SizedBox.shrink(),
            profile: const SizedBox.shrink(),
          ),
        );

    for (final locale in ['ar', 'en']) {
      // The bar as he ordered it, with Home open.
      await shoot(
          'home-tab-bar',
          Builder(
              builder: (context) =>
                  shell(context, AppLocalizations.of(context))),
          locale);
      // On the coaches tab the bar keeps the same six, in the same order.
      await tester.tap(find.byIcon(Icons.people_outline_rounded));
      await tester.pumpAndSettle();
      await tester.pumpAndSettle();
      await expectLater(find.byType(MaterialApp),
          matchesGoldenFile('goldens/home-tab-coaches-open-$locale.png'));
    }
  });
}
