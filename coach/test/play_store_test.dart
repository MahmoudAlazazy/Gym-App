@Tags(['golden'])
library;


import 'package:fit_club_coach/core/di/app_scope.dart';
import 'package:fit_club_coach/core/ui/theme/app_theme.dart';
import 'package:fit_club_coach/features/auth/domain/coach_application_state.dart';
import 'package:fit_club_coach/features/auth/domain/coach_profile.dart';
import 'package:fit_club_coach/features/auth/presentation/screens/awaiting_approval_screen.dart';
import 'package:fit_club_coach/features/auth/presentation/screens/coach_reset_password_screen.dart';
import 'package:fit_club_coach/features/auth/presentation/screens/not_a_coach_screen.dart';
import 'package:fit_club_coach/features/auth/presentation/screens/onboarding_screen.dart';
import 'package:fit_club_coach/features/auth/presentation/screens/session_unreachable_screen.dart';
import 'package:fit_club_coach/features/auth/presentation/screens/sign_in_screen.dart';
import 'package:fit_club_coach/features/auth/presentation/screens/splash_screen.dart';
import 'package:fit_club_coach/features/auth/presentation/session_cubit.dart';
import 'package:fit_club_coach/features/chat/presentation/chat_thread_cubit.dart';
import 'package:fit_club_coach/features/chat/presentation/conversations_cubit.dart';
import 'package:fit_club_coach/features/chat/presentation/screens/chat_thread_screen.dart';
import 'package:fit_club_coach/features/chat/presentation/screens/conversations_screen.dart';
import 'package:fit_club_coach/features/clients/domain/client_answers.dart';
import 'package:fit_club_coach/features/clients/domain/coach_client.dart';
import 'package:fit_club_coach/features/clients/presentation/clients_cubit.dart';
import 'package:fit_club_coach/features/clients/presentation/screens/client_detail_screen.dart';
import 'package:fit_club_coach/features/clients/presentation/screens/clients_screen.dart';
import 'package:fit_club_coach/features/coach_ai_analysis/data/analysis_pipeline.dart';
import 'package:fit_club_coach/features/coach_ai_analysis/data/analysis_report_json.dart';
import 'package:fit_club_coach/features/coach_ai_analysis/data/pose_detector.dart';
import 'package:fit_club_coach/features/coach_ai_analysis/data/video_downloader.dart';
import 'package:fit_club_coach/features/coach_ai_analysis/data/video_frame_source.dart';
import 'package:fit_club_coach/features/coach_ai_analysis/domain/analysis_report.dart';
import 'package:fit_club_coach/features/coach_ai_analysis/domain/analysis_repository.dart';
import 'package:fit_club_coach/features/coach_ai_analysis/domain/coach_review.dart';
import 'package:fit_club_coach/features/coach_ai_analysis/domain/exercise_spec.dart';
import 'package:fit_club_coach/features/coach_ai_analysis/domain/pose.dart';
import 'package:fit_club_coach/features/coach_ai_analysis/presentation/analysis_cubit.dart';
import 'package:fit_club_coach/features/coach_ai_analysis/presentation/screens/analysis_workspace_screen.dart';
import 'package:fit_club_coach/features/coach_onboarding/presentation/screens/account_screen.dart';
import 'package:fit_club_coach/features/coach_onboarding/presentation/screens/become_coach_screen.dart';
import 'package:fit_club_coach/features/coach_onboarding/presentation/screens/coach_registration_screen.dart';
import 'package:fit_club_coach/features/coach_onboarding/presentation/screens/coach_registration_success_screen.dart';
import 'package:fit_club_coach/features/form_checks/data/form_checks_repository.dart';
import 'package:fit_club_coach/features/form_checks/domain/form_check.dart';
import 'package:fit_club_coach/features/form_checks/presentation/form_checks_cubit.dart';
import 'package:fit_club_coach/features/form_checks/presentation/screens/form_check_screen.dart';
import 'package:fit_club_coach/features/form_checks/presentation/screens/form_checks_screen.dart';
import 'package:fit_club_coach/features/home/data/api_home_source.dart';
import 'package:fit_club_coach/features/home/presentation/home_cubit.dart';
import 'package:fit_club_coach/features/home/presentation/screens/home_screen.dart';
import 'package:fit_club_coach/features/meals/presentation/meals_cubit.dart';
import 'package:fit_club_coach/features/meals/presentation/screens/meal_editor_screen.dart';
import 'package:fit_club_coach/features/meals/presentation/screens/meal_library_screen.dart';
import 'package:fit_club_coach/features/memberships/data/memberships_repository.dart';
import 'package:fit_club_coach/features/memberships/domain/coach_plan.dart';
import 'package:fit_club_coach/features/memberships/domain/coach_subscription.dart';
import 'package:fit_club_coach/features/memberships/presentation/memberships_cubit.dart';
import 'package:fit_club_coach/features/memberships/presentation/screens/membership_plans_screen.dart';
import 'package:fit_club_coach/features/memberships/presentation/screens/memberships_screen.dart';
import 'package:fit_club_coach/features/profile/presentation/profile_cubit.dart';
import 'package:fit_club_coach/features/profile/presentation/screens/profile_screen.dart';
import 'package:fit_club_coach/features/programs/presentation/screens/new_program_screen.dart';
import 'package:fit_club_coach/features/programs/presentation/screens/program_detail_screen.dart';
import 'package:fit_club_coach/features/programs/presentation/screens/program_editor_screen.dart';
import 'package:fit_club_coach/features/programs/presentation/screens/program_plans_screen.dart';
import 'package:fit_club_coach/features/programs/presentation/screens/programs_screen.dart';
import 'package:fit_club_coach/features/sessions/domain/coach_session.dart';
import 'package:fit_club_coach/features/sessions/presentation/screens/session_editor_screen.dart';
import 'package:fit_club_coach/features/sessions/presentation/screens/session_schedule_screen.dart';
import 'package:fit_club_coach/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fixtures/seeded_backend.dart';
import 'support/frozen_clock.dart';
import 'support/material_icon_font.dart';

/// Google Play store captures.
///
/// Every screen is rendered from the real widget tree at 1080 x 1920 (a 360 x
/// 640 logical phone at 3x), filled by the seeded fixture so nothing is an
/// empty state. English, because English is what the app opens in.
///
/// Run, from coach/:
///   flutter test --update-goldens --tags golden test/play_store_test.dart
/// writes test/play/<name>.png at exactly 1080 x 1920. That folder is output,
/// not source: it is gitignored, and re-running the command replaces the plates
/// after any UI change. Nothing here needs a phone, a server or an emulator.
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

/// The seeded fixture's third client is a bare row with no name on it. The
/// store captures show the roster as a coach's roster looks, so this backend
/// names him and gives him the answers a real client fills in.
class _StoreBackend extends SeededBackend {
  @override
  Future<List<CoachClient>> loadClients() async => [
        ...seedClients.where((c) => c.id != 'client-c'),
        CoachClient(
          id: 'client-c',
          fullName: 'سلمى عادل',
          planName: 'برو',
          programTitle: 'تنشيف 4 أسابيع',
          programWeek: 2,
          programWeeks: 4,
          sessionsThisWeek: 2,
          joinedOn: DateTime(2026, 11, 18),
          nextSessionOn: DateTime(2026, 12, 15, 18, 0),
          nextSessionTitle: 'كارديو',
          answers: ClientAnswers(
            goal: 'lose_weight',
            experience: 'intermediate',
            daysPerWeek: 3,
            environment: 'gym',
            weightKg: 71,
            heightCm: 165,
            age: 29,
            preferredTime: 'evening',
            completed: true,
          ),
        ),
      ];
}

/// The dashboard's numbers as the server answers them, so home reads like a
/// coach's working day: two sessions today, two plans on sale, a real adherence
/// figure.
class _StoreHome implements ApiHomeSource {
  static final _today = [
    Assignment(
      id: 'assignment-today-a',
      clientId: 'client-a',
      clientName: 'نور الشربيني',
      title: 'سفلي أ',
      scheduledFor: DateTime(2026, 12, 19, 19, 0),
      status: 'scheduled',
      programId: 'program-a',
      programTitle: 'قوة 6 أسابيع',
      sent: true,
    ),
    Assignment(
      id: 'assignment-today-b',
      clientId: 'client-b',
      clientName: 'هشام فؤاد',
      title: 'جسم كامل',
      scheduledFor: DateTime(2026, 12, 19, 21, 30),
      status: 'scheduled',
      sent: true,
    ),
  ];

  @override
  Future<HomeSnapshot> load() async => HomeSnapshot(
        activeClients: 3,
        totalClients: 3,
        activePlans: 2,
        adherencePct: 86,
        estimatedMinutes: 110,
        pendingSubscriptions: 1,
        sessionsToday: _today.length,
        unreadMessages: 2,
        mealsInLibrary: 3,
        formChecksWaiting: 1,
        today: _today,
        next: _today.first,
      );
}

/// A coach who signed in but is not approved yet, so the waiting screen can be
/// captured from the real widget with the real status on it.
class _WaitingBackend extends _StoreBackend {
  _WaitingBackend(this.status);

  final CoachApplicationStatus status;

  CoachProfile get _waiting => CoachProfile(
        id: 'acct-1',
        role: 'client',
        fullName: 'محمود محمد',
        application: CoachApplicationState(
          status: status,
          submittedAt: DateTime(2026, 12, 10),
          reviewNote: status == CoachApplicationStatus.rejected
              ? 'الشهادة مش واضحة، ابعتها تاني بجودة أعلى.'
              : null,
        ),
      );

  @override
  Future<CoachProfile?> loadSignedIn() async => _waiting;

  @override
  Future<CoachProfile> signIn({required String email, required String password}) async =>
      _waiting;
}

class _NoFrames implements VideoFrameSource {
  @override
  Future<VideoClipInfo> open(String path, {int maxDimension = 640}) async =>
      throw UnimplementedError();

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
          'exercise_label': 'Squat',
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
              'label': 'Knee caves in',
              'detail': 'The knee drifts inward on the last rep.',
            },
          ],
        }),
        review: const CoachReview(formCheckId: 'clip-1', notes: 'Push the knee out.'),
      );

  @override
  Future<void> saveReport(AnalysisReport report) async {}

  @override
  Future<void> saveReview(CoachReview review) async {}
}


/// The tiers this coach sells, and the memberships against them.
class _Tiers implements MembershipsRepository {
  static const _plans = [
    CoachPlan(
      id: 'plan-1',
      name: 'Monthly coaching',
      description: 'Four live sessions a month, plus a program built for you.',
      priceCents: 180000,
      intervalMonths: 1,
      sessionsPerMonth: 4,
      features: ['4 live sessions', 'Custom program', 'Weekly check-in'],
    ),
    CoachPlan(
      id: 'plan-2',
      name: 'Three months',
      description: 'Twelve live sessions, the meal plan included.',
      priceCents: 480000,
      intervalMonths: 3,
      sessionsPerMonth: 4,
      features: ['12 live sessions', 'Custom program', 'Meal plan'],
      sortOrder: 1,
    ),
    CoachPlan(
      id: 'plan-3',
      name: 'Online only',
      description: 'A program and a meal plan, no live sessions.',
      priceCents: 90000,
      intervalMonths: 1,
      features: ['Custom program', 'Meal plan'],
      sortOrder: 2,
    ),
  ];

  @override
  Future<List<CoachPlan>> plans() async => _plans;

  @override
  Future<void> savePlan(CoachPlanDraft draft) async {}

  @override
  Future<void> retirePlan(String id) async {}

  @override
  Future<List<CoachSubscription>> subscriptions() async => [
        CoachSubscription(
          id: 'sub-1',
          clientName: 'Nour El Sherbiny',
          clientEmail: 'nour@example.test',
          planName: 'Monthly coaching',
          status: 'active',
          startedAt: DateTime(2026, 11, 2),
          currentPeriodEnd: DateTime(2027, 1, 2),
          priceCents: 180000,
        ),
        CoachSubscription(
          id: 'sub-2',
          clientName: 'Ahmed Sayed',
          clientEmail: 'ahmed@example.test',
          planName: 'Three months',
          status: 'active',
          startedAt: DateTime(2026, 10, 20),
          currentPeriodEnd: DateTime(2027, 1, 20),
          priceCents: 480000,
        ),
      ];

  @override
  Future<CoachEarnings> earnings() async => const CoachEarnings(
        commissionPercent: 15,
        grossCents: 660000,
        commissionCents: 99000,
        netCents: 561000,
        payments: 2,
      );
}

/// The clips clients sent in, one still to answer.
class _Clips implements FormChecksRepository {
  static final _checks = [
    FormCheck(
      id: 'clip-1',
      clientId: 'client-a',
      clientName: 'Nour El Sherbiny',
      exercise: 'Squat',
      status: 'pending',
      note: 'Is my depth right?',
      createdAt: DateTime(2026, 12, 14, 16, 10),
      durationSeconds: 24,
    ),
    FormCheck(
      id: 'clip-2',
      clientId: 'client-b',
      clientName: 'Ahmed Sayed',
      exercise: 'Deadlift',
      status: 'answered',
      reply: 'Keep the bar closer to the shin.',
      createdAt: DateTime(2026, 12, 12, 9, 30),
      durationSeconds: 18,
    ),
  ];

  @override
  Future<List<FormCheck>> load() async => _checks;

  @override
  Future<void> markWatched(String id) async {}

  @override
  Future<void> reply({required String id, required String body}) async {}
}

void main() {
  freezeClock();
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await _loadFonts();
  });

  const physical = Size(1080, 1920);
  const dpr = 3.0;

  Future<void> shoot(
    WidgetTester tester,
    String name,
    Widget screen, {
    SeededBackend? backend,
    Locale locale = const Locale('en'),
  }) async {
    tester.view.physicalSize = physical;
    tester.view.devicePixelRatio = dpr;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      AppScope.demo(
        backend: backend ?? _StoreBackend(),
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

    await expectLater(find.byType(MaterialApp), matchesGoldenFile('play/$name.png'));
  }

  // ---- auth and onboarding ------------------------------------------------

  testWidgets('01 splash', (tester) async {
    await shoot(tester, '01-splash', const SplashScreen());
  });

  for (var slide = 0; slide < 3; slide++) {
    testWidgets('02 walkthrough ${slide + 1}', (tester) async {
      await shoot(
        tester,
        '02-walkthrough-${slide + 1}',
        OnboardingScreen(onFinish: () {}, initialPage: slide),
      );
    });
  }

  testWidgets('03 sign in', (tester) async {
    final backend = _StoreBackend();
    final session = SessionCubit(backend);
    await session.restore();
    await shoot(tester, '03-sign-in', SignInScreen(session: session), backend: backend);
  });

  testWidgets('04 reset password', (tester) async {
    final backend = _StoreBackend();
    final session = SessionCubit(backend);
    await session.restore();
    await shoot(
      tester,
      '04-reset-password',
      CoachResetPasswordScreen(session: session, initialEmail: 'coach@fit.club'),
      backend: backend,
    );
  });

  testWidgets('05 session unreachable', (tester) async {
    final backend = _StoreBackend();
    final session = SessionCubit(backend);
    await session.restore();
    await shoot(tester, '05-session-unreachable', SessionUnreachableScreen(session: session),
        backend: backend);
  });

  testWidgets('06 become a coach', (tester) async {
    await shoot(tester, '06-become-a-coach', const BecomeCoachScreen());
  });

  testWidgets('07 account', (tester) async {
    await shoot(tester, '07-account', AccountScreen(onContinue: (_, __) {}));
  });

  for (final step in [0, 1, 2]) {
    testWidgets('08 registration step ${step + 1}', (tester) async {
      await shoot(
        tester,
        '08-registration-step${step + 1}',
        CoachRegistrationScreen(initialStep: step, initialEmail: 'coach@fit.club'),
      );
    });
  }

  testWidgets('09 registration success', (tester) async {
    await shoot(tester, '09-registration-success', const CoachRegistrationSuccessScreen());
  });

  testWidgets('10 awaiting approval', (tester) async {
    final backend = _WaitingBackend(CoachApplicationStatus.pending);
    final session = SessionCubit(backend);
    await session.restore();
    await shoot(tester, '10-awaiting-approval', AwaitingApprovalScreen(session: session),
        backend: backend);
  });

  testWidgets('11 rejected', (tester) async {
    final backend = _WaitingBackend(CoachApplicationStatus.rejected);
    final session = SessionCubit(backend);
    await session.restore();
    await shoot(tester, '11-rejected', AwaitingApprovalScreen(session: session),
        backend: backend);
  });

  testWidgets('12 not a coach', (tester) async {
    final backend = _StoreBackend();
    final session = SessionCubit(backend);
    await session.restore();
    await shoot(tester, '12-not-a-coach', NotACoachScreen(session: session), backend: backend);
  });

  // ---- the app itself -----------------------------------------------------

  testWidgets('13 home', (tester) async {
    final backend = _StoreBackend();
    final session = SessionCubit(backend);
    await session.restore();
    final home = HomeCubit(
      clients: backend,
      assignments: backend,
      meals: backend,
      apiHome: _StoreHome(),
      clock: () => testMoment,
    );
    await home.load();
    await shoot(tester, '13-home', HomeScreen(controller: home, session: session),
        backend: backend);
  });

  testWidgets('14 clients', (tester) async {
    final backend = _StoreBackend();
    final clients = ClientsCubit(backend);
    await clients.load();
    await shoot(tester, '14-clients', ClientsScreen(controller: clients), backend: backend);
  });

  testWidgets('15 client detail', (tester) async {
    final backend = _StoreBackend();
    final detail = ClientDetailCubit(backend, 'client-a');
    await detail.load();
    await shoot(tester, '15-client-detail',
        ClientDetailScreen(clientId: 'client-a', controller: detail),
        backend: backend);
  });

  testWidgets('16 conversations', (tester) async {
    final backend = _StoreBackend();
    final conversations = ConversationsCubit(backend);
    await conversations.load();
    await shoot(tester, '16-conversations', ConversationsScreen(controller: conversations),
        backend: backend);
  });

  testWidgets('17 chat thread', (tester) async {
    final backend = _StoreBackend();
    final thread = ChatThreadCubit(
      backend,
      clientId: 'client-a',
      clientName: 'نور الشربيني',
      clock: () => seedNow,
    );
    await thread.load();
    await shoot(
        tester,
        '17-chat-thread',
        ChatThreadScreen(
            clientId: 'client-a', clientName: 'نور الشربيني', controller: thread),
        backend: backend);
  });

  testWidgets('18 programs', (tester) async {
    await shoot(tester, '18-programs', const ProgramsScreen());
  });

  testWidgets('19 program detail', (tester) async {
    final backend = _StoreBackend();
    await shoot(tester, '19-program-detail',
        ProgramDetailScreen(programId: seedPrograms.first.id), backend: backend);
  });

  testWidgets('20 program plans', (tester) async {
    final backend = _StoreBackend();
    await shoot(tester, '20-program-plans', const ProgramPlansScreen(), backend: backend);
  });

  testWidgets('21 new program', (tester) async {
    await shoot(tester, '21-new-program', const NewProgramScreen());
  });

  testWidgets('22 program editor', (tester) async {
    final backend = _StoreBackend();
    await shoot(tester, '22-program-editor', ProgramEditorScreen(program: seedPrograms.first),
        backend: backend);
  });

  testWidgets('23 session schedule', (tester) async {
    final backend = _StoreBackend();
    await shoot(tester, '23-session-schedule', const SessionScheduleScreen(), backend: backend);
  });

  testWidgets('24 session editor', (tester) async {
    final backend = _StoreBackend();
    await shoot(tester, '24-session-editor', SessionEditorScreen(session: seedSessions.first),
        backend: backend);
  });

  testWidgets('25 meal library', (tester) async {
    final backend = _StoreBackend();
    final meals = MealsCubit(backend);
    await meals.load();
    await shoot(tester, '25-meal-library', MealLibraryScreen(controller: meals),
        backend: backend);
  });

  testWidgets('26 meal editor', (tester) async {
    final backend = _StoreBackend();
    final meals = await backend.loadMeals();
    await shoot(tester, '26-meal-editor', MealEditorScreen(repository: backend, meal: meals.first),
        backend: backend);
  });

  testWidgets('27 memberships', (tester) async {
    final backend = _StoreBackend();
    final memberships = MembershipsCubit(_Tiers());
    await memberships.loadMemberships();
    await shoot(tester, '27-memberships', MembershipsScreen(controller: memberships),
        backend: backend);
  });

  testWidgets('28 membership plans', (tester) async {
    final backend = _StoreBackend();
    final memberships = MembershipsCubit(_Tiers());
    await memberships.loadPlans();
    await shoot(tester, '28-membership-plans', MembershipPlansScreen(controller: memberships),
        backend: backend);
  });

  testWidgets('29 form checks', (tester) async {
    final backend = _StoreBackend();
    final checks = FormChecksCubit(_Clips());
    await checks.load();
    await shoot(tester, '29-form-checks', FormChecksScreen(controller: checks), backend: backend);
  });

  testWidgets('30 form check', (tester) async {
    final backend = _StoreBackend();
    final checks = FormChecksCubit(_Clips());
    await checks.load();
    final check = checks.state.checks.first;
    await shoot(tester, '30-form-check',
        FormCheckScreen(formCheck: check, controller: checks),
        backend: backend);
  });

  testWidgets('31 analysis workspace', (tester) async {
    final cubit = AnalysisCubit(
      formCheckId: 'clip-1',
      videoUrl: 'https://example.test/clip.mp4',
      pipeline: AnalysisPipeline(
        frames: _NoFrames(),
        detector: _NoDetector(),
        downloader: _NoDownloader(),
      ),
      repository: _AnalysisRecordRepository(),
      exercise: ExerciseSpec.match('Squat'),
    );
    await cubit.load();
    await shoot(
      tester,
      '31-analysis-workspace',
      AnalysisWorkspaceScreen(
        formCheck: const FormCheck(
          id: 'clip-1',
          clientId: 'client-a',
          clientName: 'Nour El Sherbiny',
          exercise: 'Squat',
          videoUrl: 'https://example.test/clip.mp4',
          status: 'answered',
        ),
        controller: cubit,
        onSend: (_) async => true,
      ),
    );
    await cubit.close();
  });

  testWidgets('32 profile', (tester) async {
    final backend = _StoreBackend();
    final session = SessionCubit(backend);
    await session.restore();
    await shoot(
        tester,
        '32-profile',
        ProfileScreen(controller: ProfileCubit(session), session: session),
        backend: backend);
  });
}
