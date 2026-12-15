@Tags(['golden'])
library;

import 'dart:io';

import 'package:fit_club_coach/core/di/app_scope.dart';
import 'package:fit_club_coach/core/ui/theme/app_theme.dart';
import 'package:fit_club_coach/features/auth/domain/coach_application_state.dart';
import 'package:fit_club_coach/features/auth/domain/coach_profile.dart';
import 'package:fit_club_coach/features/auth/presentation/screens/awaiting_approval_screen.dart';
import 'package:fit_club_coach/features/auth/presentation/screens/not_a_coach_screen.dart';
import 'package:fit_club_coach/features/auth/presentation/screens/onboarding_screen.dart';
import 'package:fit_club_coach/features/auth/presentation/screens/sign_in_screen.dart';
import 'package:fit_club_coach/features/auth/presentation/screens/splash_screen.dart';
import 'package:fit_club_coach/features/auth/presentation/session_controller.dart';
import 'package:fit_club_coach/features/chat/presentation/chat_controllers.dart';
import 'package:fit_club_coach/features/chat/presentation/screens/chat_thread_screen.dart';
import 'package:fit_club_coach/features/clients/presentation/clients_controller.dart';
import 'package:fit_club_coach/features/clients/presentation/screens/client_detail_screen.dart';
import 'package:fit_club_coach/features/clients/presentation/screens/clients_screen.dart';
import 'package:fit_club_coach/features/coach_onboarding/presentation/screens/account_screen.dart';
import 'package:fit_club_coach/features/coach_onboarding/presentation/screens/become_coach_screen.dart';
import 'package:fit_club_coach/features/coach_onboarding/presentation/screens/coach_registration_screen.dart';
import 'package:fit_club_coach/features/coach_onboarding/presentation/screens/coach_registration_success_screen.dart';
import 'package:fit_club_coach/features/home/presentation/home_controller.dart';
import 'package:fit_club_coach/features/home/presentation/screens/home_screen.dart';
import 'package:fit_club_coach/features/profile/presentation/profile_controller.dart';
import 'package:fit_club_coach/features/profile/presentation/screens/profile_screen.dart';
import 'package:fit_club_coach/features/programs/presentation/screens/program_editor_screen.dart';
import 'package:fit_club_coach/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fixtures/seeded_backend.dart';
import 'support/material_icon_font.dart';

/// The six captures the deck uses, rendered from the real widgets at the same
/// native size as the design goldens: 672 x 1456 (336 x 728 logical at 2x), no
/// device frame, no background.
///
/// Set DECK_DPR to render the same 336 x 728 logical viewport at a higher pixel
/// density: DECK_DPR=3 gives 1008 x 2184, DECK_DPR=4 gives 1344 x 2912. The
/// layout is identical at every density; only the raster is finer, which is what
/// keeps a one-pixel hamza alive when the deck scales a capture down. Higher
/// densities write to deck/<n>x/ so they never overwrite the 2x plates.
///
/// They come from the seeded fixture rather than demo mode, so no DEMO badge is
/// on any of them, and the numbers on screen are the fixture's own. They are
/// English, because English is what the app opens in.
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

/// Pixel density for this run: 2 (the plates) unless DECK_DPR says otherwise.
double _deckDpr() {
  final parsed = double.tryParse(Platform.environment['DECK_DPR'] ?? '');
  if (parsed == null || parsed < 1 || parsed > 4) return 2.0;
  return parsed;
}

/// A coach who signed in but is not approved yet, so the waiting screen can be
/// captured from the real widget with the real status on it.
class _WaitingBackend extends SeededBackend {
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

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await _loadFonts();
  });

  final dpr = _deckDpr();
  final deckDir = dpr == 2.0 ? 'deck' : 'deck/${dpr.toStringAsFixed(0)}x';

  Future<void> shoot(WidgetTester tester, String name, Widget screen, SeededBackend backend,
      {Locale locale = const Locale('en')}) async {
    tester.view.physicalSize = Size(336 * dpr, 728 * dpr);
    tester.view.devicePixelRatio = dpr;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      AppScope.demo(
        backend: backend,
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
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('$deckDir/$name.png'));
  }

  testWidgets('01 dashboard', (tester) async {
    final backend = SeededBackend();
    final session = SessionController(backend);
    await session.restore();
    final home = HomeController(clients: backend, assignments: backend, meals: backend);
    await home.load();
    await shoot(
      tester,
      'coach-01-dashboard',
      HomeScreen(controller: home, session: session),
      backend,
    );
  });

  testWidgets('02 clients', (tester) async {
    final backend = SeededBackend();
    final clients = ClientsController(backend);
    await clients.load();
    await shoot(tester, 'coach-02-clients', ClientsScreen(controller: clients), backend);
  });

  testWidgets('03 client detail', (tester) async {
    final backend = SeededBackend();
    final detail = ClientDetailController(backend, 'client-a');
    await detail.load();
    await shoot(
      tester,
      'coach-03-client-detail',
      ClientDetailScreen(clientId: 'client-a', controller: detail),
      backend,
    );
  });

  testWidgets('04 program editor', (tester) async {
    final backend = SeededBackend();
    await shoot(
      tester,
      'coach-04-program-editor',
      ProgramEditorScreen(program: seedPrograms.first),
      backend,
    );
  });

  testWidgets('05 chat', (tester) async {
    final backend = SeededBackend();
    final thread = ChatThreadController(
      backend,
      clientId: 'client-a',
      clientName: 'نور الشربيني',
      clock: () => seedNow,
    );
    await thread.load();
    await shoot(
      tester,
      'coach-05-chat',
      ChatThreadScreen(clientId: 'client-a', clientName: 'نور الشربيني', controller: thread),
      backend,
    );
  });

  testWidgets('06 profile', (tester) async {
    final backend = SeededBackend();
    final session = SessionController(backend);
    await session.restore();
    await shoot(
      tester,
      'coach-06-profile',
      ProfileScreen(controller: ProfileController(session), session: session),
      backend,
    );
  });

  testWidgets('07 sign in', (tester) async {
    final backend = SeededBackend();
    final session = SessionController(backend);
    await session.restore();
    await shoot(tester, 'coach-07-sign-in', SignInScreen(session: session), backend,
        locale: const Locale('en'));
  });

  testWidgets('08 not a coach', (tester) async {
    final backend = SeededBackend();
    final session = SessionController(backend);
    await session.restore();
    await shoot(tester, 'coach-08-not-a-coach', NotACoachScreen(session: session), backend,
        locale: const Locale('en'));
  });

  testWidgets('09 splash', (tester) async {
    final backend = SeededBackend();
    await shoot(tester, 'coach-09-splash', const SplashScreen(), backend,
        locale: const Locale('en'));
  });

  for (var slide = 0; slide < 3; slide++) {
    testWidgets('1${slide + 1} walkthrough ${slide + 1}', (tester) async {
      final backend = SeededBackend();
      await shoot(
        tester,
        'coach-1${slide + 1}-walkthrough-${slide + 1}',
        OnboardingScreen(onFinish: () {}, initialPage: slide),
        backend,
        locale: const Locale('en'),
      );
    });
  }

  testWidgets('14 awaiting approval en', (tester) async {
    final backend = _WaitingBackend(CoachApplicationStatus.pending);
    final session = SessionController(backend);
    await session.restore();
    await shoot(tester, 'coach-14-awaiting-en',
        AwaitingApprovalScreen(session: session), backend,
        locale: const Locale('en'));
  });

  testWidgets('15 awaiting approval ar', (tester) async {
    final backend = _WaitingBackend(CoachApplicationStatus.pending);
    final session = SessionController(backend);
    await session.restore();
    await shoot(tester, 'coach-15-awaiting-ar',
        AwaitingApprovalScreen(session: session), backend,
        locale: const Locale('ar'));
  });

  testWidgets('16 rejected ar', (tester) async {
    final backend = _WaitingBackend(CoachApplicationStatus.rejected);
    final session = SessionController(backend);
    await session.restore();
    await shoot(tester, 'coach-16-rejected-ar',
        AwaitingApprovalScreen(session: session), backend,
        locale: const Locale('ar'));
  });

  testWidgets('17 become a coach en', (tester) async {
    final backend = SeededBackend();
    await shoot(tester, 'coach-17-become-coach',
        const BecomeCoachScreen(), backend, locale: const Locale('en'));
  });

  testWidgets('18 account en', (tester) async {
    final backend = SeededBackend();
    await shoot(tester, 'coach-18-account',
        AccountScreen(onContinue: (_, __) {}), backend, locale: const Locale('en'));
  });

  for (final step in [0, 1, 2]) {
    testWidgets('${19 + step} registration step ${step + 1} en', (tester) async {
      final backend = SeededBackend();
      await shoot(
        tester,
        'coach-${19 + step}-registration-step${step + 1}',
        CoachRegistrationScreen(initialStep: step, initialEmail: 'coach@fit.club'),
        backend,
        locale: const Locale('en'),
      );
    });
  }

  testWidgets('22 success en', (tester) async {
    final backend = SeededBackend();
    await shoot(tester, 'coach-22-success', const CoachRegistrationSuccessScreen(),
        backend, locale: const Locale('en'));
  });
}
