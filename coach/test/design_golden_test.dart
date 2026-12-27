@Tags(['golden'])
library;

import 'package:fit_club_coach/core/demo/demo_backend.dart';
import 'package:fit_club_coach/core/di/app_scope.dart';
import 'package:fit_club_coach/core/ui/theme/app_theme.dart';
import 'package:fit_club_coach/features/auth/presentation/screens/onboarding_screen.dart';
import 'package:fit_club_coach/features/auth/presentation/screens/splash_screen.dart';
import 'package:fit_club_coach/features/coach_onboarding/presentation/screens/coach_registration_screen.dart';
import 'package:fit_club_coach/features/coach_onboarding/presentation/screens/coach_verify_email_screen.dart';
import 'package:fit_club_coach/features/auth/presentation/screens/sign_in_screen.dart';
import 'package:fit_club_coach/features/auth/presentation/session_cubit.dart';
import 'package:fit_club_coach/features/chat/presentation/chat_thread_cubit.dart';
import 'package:fit_club_coach/features/chat/presentation/conversations_cubit.dart';
import 'package:fit_club_coach/features/chat/presentation/screens/chat_thread_screen.dart';
import 'package:fit_club_coach/features/chat/presentation/screens/conversations_screen.dart';
import 'package:fit_club_coach/features/clients/presentation/clients_cubit.dart';
import 'package:fit_club_coach/features/clients/presentation/screens/client_detail_screen.dart';
import 'package:fit_club_coach/features/clients/presentation/screens/clients_screen.dart';
import 'package:fit_club_coach/features/coach_ai_analysis/data/analysis_pipeline.dart';
import 'package:fit_club_coach/features/coach_ai_analysis/data/pose_detector.dart';
import 'package:fit_club_coach/features/coach_ai_analysis/data/video_downloader.dart';
import 'package:fit_club_coach/features/coach_ai_analysis/data/video_frame_source.dart';
import 'package:fit_club_coach/features/coach_ai_analysis/domain/analysis_report.dart';
import 'package:fit_club_coach/features/coach_ai_analysis/data/analysis_report_json.dart';
import 'package:fit_club_coach/features/coach_ai_analysis/domain/analysis_repository.dart';
import 'package:fit_club_coach/features/coach_ai_analysis/domain/coach_review.dart';
import 'package:fit_club_coach/features/coach_ai_analysis/domain/exercise_spec.dart';
import 'package:fit_club_coach/features/coach_ai_analysis/domain/pose.dart';
import 'package:fit_club_coach/features/coach_ai_analysis/presentation/analysis_cubit.dart';
import 'package:fit_club_coach/features/coach_ai_analysis/presentation/screens/analysis_workspace_screen.dart';
import 'package:fit_club_coach/features/form_checks/domain/form_check.dart';
import 'package:fit_club_coach/features/home/presentation/home_cubit.dart';
import 'package:fit_club_coach/features/home/presentation/screens/home_screen.dart';
import 'package:fit_club_coach/features/meals/presentation/meals_cubit.dart';
import 'package:fit_club_coach/features/meals/presentation/screens/meal_editor_screen.dart';
import 'package:fit_club_coach/features/meals/presentation/screens/meal_library_screen.dart';
import 'package:fit_club_coach/features/profile/presentation/profile_cubit.dart';
import 'package:fit_club_coach/features/profile/presentation/screens/profile_screen.dart';
import 'package:fit_club_coach/features/programs/presentation/screens/program_editor_screen.dart';
import 'package:fit_club_coach/features/programs/presentation/screens/programs_screen.dart';
import 'package:fit_club_coach/features/sessions/presentation/screens/session_editor_screen.dart';
import 'package:fit_club_coach/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/frozen_clock.dart';
import 'support/material_icon_font.dart';

/// Design regression tests.
///
/// Every screen is rendered from the real widget tree at 672 x 1456 (a 336 x
/// 728 logical phone at 2x) and compared with the PNG in test/goldens. Run:
///   flutter test --update-goldens     (re-record after an intended change)
///   flutter test                      (fail if a pixel moved)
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

  // Icons render as empty boxes in a widget test unless their font is loaded.
  final iconFile = materialIconFont();
  if (iconFile != null) {
    final bytes = await iconFile.readAsBytes();
    final loader = FontLoader('MaterialIcons')
      ..addFont(Future.value(ByteData.view(bytes.buffer)));
    await loader.load();
  }
}

/// A fixed moment, so a screen that shows a time or a date renders the same
/// picture on every run.
final DateTime _fixedNow = DateTime(2026, 12, 14, 18, 30);

class _NoFrames implements VideoFrameSource {
  @override
  Future<VideoClipInfo> open(String path, {int maxDimension = 640}) async => throw UnimplementedError();

  @override
  Stream<RgbaFrame> sample({required double sampleFps, bool Function()? isCancelled}) async* {}

  @override
  Future<void> close() async {}
}

class _NoDetector implements PoseDetector {
  @override
  Future<void> open() async {}

  @override
  Future<PoseFrame> detect(RgbaFrame frame) async => throw UnimplementedError();

  @override
  Future<void> close() async {}
}

class _NoDownloader implements VideoDownloader {
  @override
  Future<String> fetch(String url,
          {required String intoFileName,
          void Function(double progress)? onProgress,
          bool Function()? isCancelled}) async =>
      throw UnimplementedError();

  @override
  Future<void> discard(String path) async {}
}

class _AnalysisRecordRepository implements AnalysisRepository {
  @override
  Future<AnalysisRecord> load(String formCheckId) async => AnalysisRecord(
        report: analysisReportFromJson(formCheckId, {
          'exercise_id': 'squat',
          'exercise_label': 'سكوات',
          'status': 'completed',
          'sampled_frames': 24,
          'pose_frames': 21,
          'confidence': 0.82,
          'repetitions': [
            {'index': 1, 'start_ms': 0, 'end_ms': 1400, 'depth_angle': 92.0},
            {'index': 2, 'start_ms': 1600, 'end_ms': 3000, 'depth_angle': 88.0},
          ],
          'issues': [
            {
              'code': 'knee_travel',
              'severity': 'moderate',
              'label': 'الركبة بتدخل لجوه',
              'detail': 'الركبة بتميل لجوه في آخر التكرار.',
            },
          ],
        }),
        review: const CoachReview(formCheckId: 'clip-1', notes: 'ركّز على دفع الركبة لبره.'),
      );

  @override
  Future<void> saveReport(AnalysisReport report) async {}

  @override
  Future<void> saveReview(CoachReview review) async {}
}

void main() {
  freezeClock();
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await _loadFonts();
  });

  Future<void> shoot(
    WidgetTester tester,
    String name,
    Widget screen, {
    Size physical = const Size(672, 1456),
    Locale locale = const Locale('ar'),
    DemoBackend? backend,
  }) async {
    tester.view.physicalSize = physical;
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      AppScope.demo(
        backend: backend ?? DemoBackend(instant: true, at: _fixedNow),
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.dark,
          locale: locale,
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
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/$name.png'),
    );
  }

  testWidgets('sign in', (tester) async {
    final demo = DemoBackend(instant: true, at: _fixedNow);
    final session = SessionCubit(demo);
    await session.restore();
    await shoot(tester, 'sign-in', SignInScreen(session: session), backend: demo);
  });

  testWidgets('home', (tester) async {
    final demo = DemoBackend(instant: true, at: _fixedNow);
    final session = SessionCubit(demo);
    await session.restore();
    final home = HomeCubit(clients: demo, assignments: demo, meals: demo);
    await home.load();
    await shoot(
      tester,
      'home',
      HomeScreen(controller: home, session: session),
      backend: demo,
    );
  });

  testWidgets('clients', (tester) async {
    final demo = DemoBackend(instant: true, at: _fixedNow);
    final clients = ClientsCubit(demo);
    await clients.load();
    await shoot(tester, 'clients', ClientsScreen(controller: clients), backend: demo);
  });

  testWidgets('client detail', (tester) async {
    final demo = DemoBackend(instant: true, at: _fixedNow);
    final detail = ClientDetailCubit(demo, 'c1');
    await detail.load();
    await shoot(
      tester,
      'client-detail',
      ClientDetailScreen(clientId: 'c1', controller: detail),
      backend: demo,
    );
  });

  testWidgets('meal library', (tester) async {
    final demo = DemoBackend(instant: true, at: _fixedNow);
    final meals = MealsCubit(demo);
    await meals.load();
    await shoot(
      tester,
      'meal-library',
      MealLibraryScreen(controller: meals),
      backend: demo,
    );
  });

  testWidgets('meal editor', (tester) async {
    final demo = DemoBackend(instant: true, at: _fixedNow);
    final meals = await demo.loadMeals();
    await shoot(
      tester,
      'meal-editor',
      MealEditorScreen(repository: demo, meal: meals.first),
      backend: demo,
    );
  });

  testWidgets('conversations', (tester) async {
    final demo = DemoBackend(instant: true, at: _fixedNow);
    final conversations = ConversationsCubit(demo);
    await conversations.load();
    await shoot(
      tester,
      'conversations',
      ConversationsScreen(controller: conversations),
      backend: demo,
    );
  });

  testWidgets('chat thread', (tester) async {
    final demo = DemoBackend(instant: true, at: _fixedNow);
    final thread = ChatThreadCubit(demo, clientId: 'c1', clientName: 'أحمد سيد', clock: () => _fixedNow);
    await thread.load();
    await shoot(
      tester,
      'chat-thread',
      ChatThreadScreen(clientId: 'c1', clientName: 'أحمد سيد', controller: thread),
      backend: demo,
    );
  });

  testWidgets('programs', (tester) async {
    await shoot(tester, 'programs', const ProgramsScreen());
  });

  testWidgets('program editor', (tester) async {
    final demo = DemoBackend(instant: true, at: _fixedNow);
    final programs = await demo.loadPrograms();
    await shoot(
      tester,
      'program-editor',
      ProgramEditorScreen(program: programs.first),
      backend: demo,
    );
  });

  testWidgets('session editor', (tester) async {
    final demo = DemoBackend(instant: true, at: _fixedNow);
    final sessions = await demo.loadSessions();
    await shoot(
      tester,
      'session-editor',
      SessionEditorScreen(session: sessions.first),
      backend: demo,
    );
  });

  testWidgets('analysis workspace', (tester) async {
    final cubit = AnalysisCubit(
      formCheckId: 'clip-1',
      videoUrl: 'https://example.test/clip.mp4',
      pipeline: AnalysisPipeline(
        frames: _NoFrames(),
        detector: _NoDetector(),
        downloader: _NoDownloader(),
      ),
      repository: _AnalysisRecordRepository(),
      exercise: ExerciseSpec.match('سكوات'),
    );
    await cubit.load();
    await shoot(
      tester,
      'analysis-workspace',
      AnalysisWorkspaceScreen(
        formCheck: const FormCheck(
          id: 'clip-1',
          clientId: 'c1',
          clientName: 'أحمد سيد',
          exercise: 'سكوات',
          videoUrl: 'https://example.test/clip.mp4',
          status: 'answered',
        ),
        controller: cubit,
        onSend: (_) async => true,
      ),
    );
    await cubit.close();
  });

  testWidgets('profile', (tester) async {
    final demo = DemoBackend(instant: true, at: _fixedNow);
    final session = SessionCubit(demo);
    await session.restore();
    await shoot(
      tester,
      'profile',
      ProfileScreen(controller: ProfileCubit(session), session: session),
      backend: demo,
    );
  });

  testWidgets('splash', (tester) async {
    await shoot(tester, 'splash', const SplashScreen());
  });

  testWidgets('onboarding, first slide', (tester) async {
    await shoot(tester, 'onboarding-1',
        OnboardingScreen(onFinish: () {}, initialPage: 0));
  });

  testWidgets('onboarding, second slide', (tester) async {
    await shoot(tester, 'onboarding-2',
        OnboardingScreen(onFinish: () {}, initialPage: 1));
  });

  testWidgets('onboarding, third slide', (tester) async {
    await shoot(tester, 'onboarding-3',
        OnboardingScreen(onFinish: () {}, initialPage: 2));
  });

  testWidgets('coach registration, first step', (tester) async {
    await shoot(tester, 'registration-1', const CoachRegistrationScreen());
  });

  testWidgets('coach verify email', (tester) async {
    await shoot(
        tester,
        'verify-email',
        CoachVerifyEmailScreen(
          email: 'ahmed.shawky@fitclub.app',
          onVerify: (code) async => true,
          onResend: () async {},
        ));
  });

  testWidgets('sign in, English', (tester) async {
    final demo = DemoBackend(instant: true, at: _fixedNow);
    final session = SessionCubit(demo);
    await session.restore();
    await shoot(
      tester,
      'sign-in-en',
      SignInScreen(session: session),
      locale: const Locale('en'),
      backend: demo,
    );
  });
}
