// Real captures of the coach's nutrition editor and session editor, against the
// live API. The plan is read from the API inside runAsync, then handed to the
// shipped editor through its own repository seam.
//
//   flutter test tool/coach_plan_preview_test.dart --update-goldens
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fit_club_coach/core/network/api_client.dart';
import 'package:fit_club_coach/core/network/token_store.dart';
import 'package:fit_club_coach/core/ui/theme/app_theme.dart';
import 'package:fit_club_coach/features/auth/data/api_coach_repository.dart';
import 'package:fit_club_coach/features/nutrition/api_nutrition_repository.dart';
import 'package:fit_club_coach/features/nutrition/nutrition_plan.dart';
import 'package:fit_club_coach/features/nutrition/nutrition_plan_screen.dart';
import 'package:fit_club_coach/features/sessions/domain/coach_session.dart';
import 'package:fit_club_coach/features/sessions/presentation/screens/session_editor_screen.dart';
import 'package:fit_club_coach/l10n/generated/app_localizations.dart';

const _base = 'https://fitclub-api-9nnt.onrender.com';
const _email = 'demo.coach1@fitclub-demo.test';
const _password = 'Demo!2026';
const _clientId = '59eba319-3825-438f-82b7-eecec99af56b';
const _clientName = 'Seif El Din';

/// The shipped repository with the live plan already in hand.
class _Preloaded extends ApiNutritionRepository {
  _Preloaded(this.plan_, ApiClient client) : super(client);

  final NutritionPlan? plan_;

  @override
  Future<NutritionPlan?> forClient(String clientId) async => plan_;
}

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
  final iconFile =
      File('/tmp/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  if (iconFile.existsSync()) {
    final bytes = await iconFile.readAsBytes();
    final loader = FontLoader('MaterialIcons')
      ..addFont(Future.value(ByteData.view(bytes.buffer)));
    await loader.load();
  }
}

Future<void> _shoot(WidgetTester tester, String name, Widget screen,
    {String locale = 'ar'}) async {
  tester.view.physicalSize = const Size(672, 1456);
  tester.view.devicePixelRatio = 2.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: AppTheme.dark,
    locale: Locale(locale),
    supportedLocales: const [Locale('en'), Locale('ar')],
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    home: KeyedSubtree(key: ValueKey('$name-$locale'), child: screen),
  ));
  await tester.pumpAndSettle();
  await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/$name.png'));
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    HttpOverrides.global = null;
    await _loadFonts();
  });

  testWidgets('the coach plan editor and a session with prescribed loads', (tester) async {
    final tokens = InMemoryTokenStore();
    final api = ApiClient(tokenStore: tokens, baseUrl: _base);
    late NutritionPlan? plan;
    await tester.runAsync(() async {
      await ApiCoachRepository(api: api, tokens: tokens).signIn(email: _email, password: _password);
      plan = await ApiNutritionRepository(api).forClient(_clientId);
    });
    expect(plan, isNotNull, reason: 'the live plan must exist for a real capture');

    // 3. The coach's editor, with the plan he built for this client.
    await _shoot(
      tester,
      'pv-coach-nutrition-editor',
      NutritionPlanScreen(
        clientId: _clientId,
        clientName: _clientName,
        repository: _Preloaded(plan, api),
      ),
    );

    // 4a. The session editor: sets, reps and the prescribed weight per exercise.
    await _shoot(
      tester,
      'pv-coach-session-editor',
      SessionEditorScreen(
        session: const CoachSession(
          id: 'preview',
          title: 'Push Day',
          exercises: [
            SessionExercise(name: 'Bench press', sets: 4, reps: '10', restSeconds: 90, targetWeightKg: 40),
            SessionExercise(name: 'Overhead press', sets: 3, reps: '12', restSeconds: 60, targetWeightKg: 20),
            SessionExercise(name: 'Push-ups', sets: 3, reps: '15', restSeconds: 45),
          ],
        ),
      ),
    );
  });
}
