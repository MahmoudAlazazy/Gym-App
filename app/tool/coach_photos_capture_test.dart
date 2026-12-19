// Capture: the coach's own photo on his card and on his page, and the bundled
// coach artwork when he has none. Reads the live directory.
//
//   flutter test --no-pub tool/coach_photos_capture_test.dart --update-goldens
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/network/api_client.dart';
import 'package:gym_app/core/network/token_store.dart';
import 'package:gym_app/core/ui/navigation/root_shell.dart';
import 'package:gym_app/core/ui/theme/app_theme.dart';
import 'package:gym_app/core/ui/widgets/chat_bubble.dart';
import 'package:gym_app/features/home/domain/entities/home_overview.dart';
import 'package:gym_app/features/home/domain/repositories/home_repository.dart';
import 'package:gym_app/features/home/domain/usecases/load_home_overview.dart';
import 'package:gym_app/features/home/presentation/home_controller.dart';
import 'package:gym_app/features/home/presentation/screens/home_screen.dart';
import 'package:gym_app/features/coaches/data/datasources/api_coach_data_source.dart';
import 'package:gym_app/features/coaches/data/repositories/coach_directory_repository_impl.dart';
import 'package:gym_app/features/coaches/domain/entities/coach.dart';
import 'package:gym_app/features/coaches/domain/usecases/load_coaches.dart';
import 'package:gym_app/features/coaches/presentation/coaches_controller.dart';
import 'package:gym_app/features/coaches/presentation/screens/coach_profile_screen.dart';
import 'package:gym_app/features/coaches/presentation/screens/coaches_screen.dart';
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

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    HttpOverrides.global = null;
    await _loadFonts();
  });

  testWidgets('the coach directory as the server returns it', (tester) async {
    final tokens = InMemoryTokenStore();
    final api = ApiClient(
        tokenStore: tokens, baseUrl: 'https://fitclub-api-9nnt.onrender.com');
    await tester.runAsync(() async {
      await tokens.save(
          accessToken: File('/tmp/user_tok.txt').readAsStringSync().trim(),
          refreshToken: 'unused');
    });
    final directory = CoachDirectoryRepositoryImpl(ApiCoachDataSource(api));
    final controller = CoachesController(LoadCoaches(directory));
    late List<Coach> coaches;
    await tester.runAsync(() async {
      await controller.load();
      coaches = await directory.listed(limit: 50);
    });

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
          () => Future<void>.delayed(const Duration(milliseconds: 600)));
      await tester.pumpAndSettle();
      await expectLater(find.byType(MaterialApp),
          matchesGoldenFile('goldens/$name-$locale.png'));
    }

    for (final locale in ['ar', 'en']) {
      await shoot(
          'coach-photos-list', CoachesScreen(controller: controller), locale);
    }

    // His page: the same photo, full bleed.
    final first = coaches.firstWhere((c) => c.displayName == 'Karim Mostafa',
        orElse: () => coaches.first);
    await shoot('coach-photos-profile',
        CoachProfileScreen(coach: first, capture: false), 'ar');

    // The same list inside the client's shell, so the bar is in the picture:
    // the coaches route keeps Home first and the coaches tab selected.
    final home = HomeController(LoadHomeOverview(_Home()));
    await tester.runAsync(home.load);
    for (final locale in ['ar', 'en']) {
      await shoot(
          'coach-photos-in-shell',
          Builder(
            builder: (context) {
              final l = AppLocalizations.of(context);
              return RootShell(
                floatingAction: ChatBubble(onTap: () {}),
                initialIndex: 0,
                tabs: clientTabs(
                  l: l,
                  home: HomeScreen(controller: home, showTabBar: false),
                  coaches: CoachesScreen(controller: controller),
                  plan: const SizedBox.shrink(),
                  progress: const SizedBox.shrink(),
                  library: const SizedBox.shrink(),
                  profile: const SizedBox.shrink(),
                ),
              );
            },
          ),
          locale);
    }

    // Let the list's search debounce fire before the tree goes away.
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 600));
  });
}
