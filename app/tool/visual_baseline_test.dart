import 'dart:io';
import 'dart:typed_data';

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/ui/theme/app_theme.dart';
import 'package:gym_app/features/coaches/presentation/screens/coach_profile_screen.dart';
import 'package:gym_app/features/home/domain/entities/home_overview.dart';
import 'package:gym_app/features/home/domain/repositories/home_repository.dart';
import 'package:gym_app/features/home/domain/usecases/load_home_overview.dart';
import 'package:gym_app/features/home/presentation/home_cubit.dart';
import 'package:gym_app/features/home/presentation/screens/home_screen.dart';
import 'package:gym_app/features/plan/domain/entities/week_plan.dart';
import 'package:gym_app/features/plan/domain/repositories/week_plan_repository.dart';
import 'package:gym_app/features/plan/domain/usecases/load_week_plan.dart';
import 'package:gym_app/features/plan/presentation/screens/your_plan_screen.dart';
import 'package:gym_app/features/plan/presentation/week_plan_cubit.dart';
import 'package:gym_app/features/memberships/domain/entities/membership_plan.dart';
import 'package:gym_app/features/memberships/presentation/screens/membership_detail_screen.dart';
import 'package:fpdart/fpdart.dart';
import 'package:gym_app/core/error/app_failure.dart';
import 'package:gym_app/features/chat/domain/entities/chat_attachment.dart';
import 'package:gym_app/features/chat/domain/entities/chat_message.dart';
import 'package:gym_app/features/chat/domain/repositories/chat_repository.dart';
import 'package:gym_app/features/chat/domain/usecases/chat_usecases.dart';
import 'package:gym_app/features/chat/presentation/chat_thread_cubit.dart';
import 'package:gym_app/features/chat/presentation/screens/chat_screen.dart';
import 'package:gym_app/features/form_check/presentation/screens/form_check_screen.dart';
import 'package:gym_app/features/meals/presentation/screens/meal_check_in_screen.dart';
import 'package:gym_app/features/meals/presentation/screens/meal_log_screen.dart';
import 'package:gym_app/features/notifications/presentation/screens/notifications_screen.dart';
import 'package:gym_app/features/progress/domain/entities/progress_summary.dart';
import 'package:gym_app/features/progress/domain/repositories/progress_repository.dart';
import 'package:gym_app/features/progress/domain/usecases/load_progress.dart';
import 'package:gym_app/features/progress/presentation/progress_cubit.dart';
import 'package:gym_app/features/progress/presentation/screens/progress_screen.dart';
import 'package:gym_app/features/workouts/presentation/screens/workout_builder_screen.dart';
import 'package:gym_app/features/workouts/presentation/screens/exercise_detail_screen.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

/// Independent visual baselines, kept outside test/goldens on purpose.
///
/// A golden only proves a screen did not move since it was last recorded, and
/// the record itself can be wrong: the subscription screen's golden was already
/// out of date with its own code when it was imported, so 49 green goldens said
/// nothing about the design being the owner's. These pictures are taken before a
/// refactor and compared by eye after it, and they live in docs/ so they are
/// read as evidence rather than as a test fixture.
///
/// Record:  flutter test tool/visual_baseline_test.dart --update-goldens
/// They are recorded, not asserted: this file is the camera, the comparison is
/// a person looking at two pictures.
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

/// 'before' or 'after': which side of the change is being recorded. Pass it with
///   flutter test tool/visual_baseline_test.dart --update-goldens --dart-define=BASELINE_FILE=after
const _file = String.fromEnvironment('BASELINE_FILE', defaultValue: 'before');

void main() {
  setUpAll(_loadFonts);

  Future<void> shoot(
    WidgetTester tester,
    String name,
    String file,
    Widget screen, {
    Size physical = const Size(672, 1456),
    Locale? locale,
    bool settle = true,
    bool perLocale = false,
  }) async {
    tester.view.physicalSize = physical;
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      locale: locale,
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: screen,
    ));
    // A bundled picture has no bytes until it is decoded, and a frame captured
    // before that shows a hole where the coach's photo is. The golden harness
    // does this too; without it the baseline was a screen with no photo.
    await tester.runAsync(() async {
      for (final element in find.byType(Image).evaluate()) {
        await precacheImage(
          (element.widget as Image).image,
          element,
          onError: (Object _, StackTrace? __) {},
        );
      }
    });
    await tester.pump(const Duration(milliseconds: 400));
    // A spinner never settles, so the loading shots are taken after a fixed
    // pump instead of waiting for quiet.
    if (settle) {
      await tester.pumpAndSettle();
    } else {
      await tester.pump(const Duration(milliseconds: 200));
    }
    // A screen shot in two languages writes two files, or the second run
    // silently overwrites the first.
    final suffix =
        perLocale ? (locale?.languageCode == 'ar' ? '-ar' : '-en') : '';
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../../docs/visual-baseline/$name/$file$suffix.png'),
    );
  }

  // The same widget, the same fixture and the same viewport the goldens use, so
  // the two can be read side by side.
  testWidgets('exercise detail', (tester) async {
    await shoot(
        tester,
        'exercise-detail',
        _file,
        const ExerciseDetailScreen(
          name: 'Barbell Bench Press',
          bodyPart: 'chest',
          equipment: 'barbell',
          setsReps: '4 sets x 10 reps',
          instructions: [
            'Lie on a flat bench with your eyes under the bar and your feet flat on the floor.',
            'Grip the bar slightly wider than shoulder width and unrack it.',
            'Lower the bar to your mid chest, keeping your elbows at about 45 degrees.',
            'Press the bar back up until your arms are straight.',
          ],
        ));
  });

  testWidgets('coach profile', (tester) async {
    await shoot(tester, 'coach-profile', _file, const CoachProfileScreen());
  });

  testWidgets('home', (tester) async {
    await shoot(tester, 'home', _file, const HomeScreen());
  });

  // The same two tiers the golden uses, so the two pictures can be read side by
  // side.
  testWidgets('membership detail', (tester) async {
    await shoot(
      tester,
      'membership-detail',
      _file,
      const MembershipDetailScreen(
        coachName: 'Ahmed Khaled',
        plans: [
          MembershipPlan(
            id: 'demo-pro',
            coachId: 'demo-coach',
            name: 'Pro',
            priceMinor: 129900,
            intervalMonths: 3,
            description: 'Program plus a monthly review.',
            sessionsPerMonth: 4,
            features: ['Everything in Basic', 'Monthly check-in with your coach'],
          ),
          MembershipPlan(
            id: 'demo-basic',
            coachId: 'demo-coach',
            name: 'Basic',
            priceMinor: 45000,
            intervalMonths: 1,
            sessionsPerMonth: 4,
            features: ['4 sessions', 'Weekly follow-up'],
          ),
        ],
        demo: true,
      ),
    );
  });

  // The screens that carry the demo badge. Recorded before the badge comes off
  // and after, so the only difference on the page is the badge itself.
  testWidgets('meal log', (tester) async {
    await shoot(tester, 'meal-log', _file, const MealLogScreen());
  });

  testWidgets('meal check in', (tester) async {
    await shoot(
        tester, 'meal-check-in', _file,
        const MealCheckInScreen(coachName: 'Ahmed Khaled'));
  });

  testWidgets('workout builder', (tester) async {
    await shoot(tester, 'workout-builder', _file, const WorkoutBuilderScreen());
  });

  testWidgets('notifications', (tester) async {
    await shoot(tester, 'notifications', _file, const NotificationsScreen());
  });

  testWidgets('form check', (tester) async {
    await shoot(tester, 'form-check', _file, const FormCheckScreen());
  });

  testWidgets('progress', (tester) async {
    await shoot(tester, 'progress', _file, const ProgressScreen());
  });

  testWidgets('chat', (tester) async {
    await shoot(tester, 'chat', _file,
        const ChatScreen(coachName: 'Ahmed Khaled'));
  });

  // The two states the progress page shows before it has numbers: a read that
  // has not answered, and a read that came back with nothing. Both in the two
  // languages, because the empty text is translated.
  testWidgets('progress loading - english', (tester) async {
    await shoot(tester, 'progress-loading', _file,
        ProgressScreen(controller: _loadingProgress()),
        settle: false, perLocale: true);
  });

  testWidgets('progress loading - arabic', (tester) async {
    await shoot(tester, 'progress-loading', _file,
        ProgressScreen(controller: _loadingProgress()),
        locale: const Locale('ar'),
        settle: false, perLocale: true);
  });

  testWidgets('progress empty - english', (tester) async {
    await shoot(tester, 'progress-empty', _file,
        ProgressScreen(controller: _emptyProgress()), perLocale: true);
  });

  testWidgets('progress empty - arabic', (tester) async {
    await shoot(tester, 'progress-empty', _file,
        ProgressScreen(controller: _emptyProgress()),
        locale: const Locale('ar'), perLocale: true);
  });
  // The same two states for the home and the plan screens.
  testWidgets('home loading - english', (tester) async {
    await shoot(tester, 'home-loading', _file,
        HomeScreen(controller: _loadingHome()), settle: false, perLocale: true);
  });

  testWidgets('home loading - arabic', (tester) async {
    await shoot(tester, 'home-loading', _file, HomeScreen(controller: _loadingHome()),
        locale: const Locale('ar'), settle: false, perLocale: true);
  });

  testWidgets('home empty - english', (tester) async {
    await shoot(tester, 'home-empty', _file, HomeScreen(controller: _nothingHome()), perLocale: true);
  });

  testWidgets('home empty - arabic', (tester) async {
    await shoot(tester, 'home-empty', _file, HomeScreen(controller: _nothingHome()),
        locale: const Locale('ar'), perLocale: true);
  });

  testWidgets('plan loading - english', (tester) async {
    await shoot(tester, 'plan-loading', _file,
        YourPlanScreen(controller: _loadingPlan()), settle: false, perLocale: true);
  });

  testWidgets('plan loading - arabic', (tester) async {
    await shoot(tester, 'plan-loading', _file,
        YourPlanScreen(controller: _loadingPlan()),
        locale: const Locale('ar'), settle: false, perLocale: true);
  });

  testWidgets('plan empty - english', (tester) async {
    await shoot(tester, 'plan-empty', _file, YourPlanScreen(controller: _nothingPlan()), perLocale: true);
  });

  testWidgets('plan empty - arabic', (tester) async {
    await shoot(tester, 'plan-empty', _file, YourPlanScreen(controller: _nothingPlan()),
        locale: const Locale('ar'), perLocale: true);
  });

  // The chat with a coach he has not written to yet, and the same thread while
  // the first read is still running.
  testWidgets('chat empty - english', (tester) async {
    await shoot(tester, 'chat-empty', _file,
        ChatScreen(coachName: 'Ahmed Khaled', cubit: _emptyChat()), perLocale: true);
  });

  testWidgets('chat empty - arabic', (tester) async {
    await shoot(tester, 'chat-empty', _file,
        ChatScreen(coachName: 'Ahmed Khaled', cubit: _emptyChat()),
        locale: const Locale('ar'), perLocale: true);
  });

  testWidgets('chat loading - english', (tester) async {
    await shoot(tester, 'chat-loading', _file,
        ChatScreen(coachName: 'Ahmed Khaled', cubit: _loadingChat()),
        settle: false, perLocale: true);
  });

  testWidgets('chat loading - arabic', (tester) async {
    await shoot(tester, 'chat-loading', _file,
        ChatScreen(coachName: 'Ahmed Khaled', cubit: _loadingChat()),
        locale: const Locale('ar'), settle: false, perLocale: true);
  });
}

/// A thread with nothing in it, and a thread whose read never answers.
class _EmptyChat implements ChatRepository {

  @override
  Future<Either<AppFailure, List<ChatMessage>>> olderThan(DateTime before,
          {int limit = 50}) async =>
      right(const <ChatMessage>[]);
  @override
  Future<Either<AppFailure, List<ChatMessage>>> conversation() async =>
      const Right(<ChatMessage>[]);

  @override
  Stream<List<ChatMessage>> watch() => const Stream<List<ChatMessage>>.empty();

  @override
  Stream<bool> peerTyping() => const Stream<bool>.empty();

  @override
  Future<Either<AppFailure, Unit>> send(String body, {String? clientToken}) async =>
      const Right(unit);

  @override
  Future<Either<AppFailure, Unit>> sendAttachment(ChatAttachment attachment,
          {String? clientToken, void Function(double progress)? onProgress}) async =>
      const Right(unit);

  @override
  Future<Either<AppFailure, Unit>> deleteMessage(String messageId,
          {required bool forEveryone}) async =>
      const Right(unit);

  @override
  Future<Either<AppFailure, Unit>> setTyping(bool typing) async =>
      const Right(unit);
}

class _NeverChat implements ChatRepository {

  @override
  Future<Either<AppFailure, List<ChatMessage>>> olderThan(DateTime before,
          {int limit = 50}) async =>
      right(const <ChatMessage>[]);
  @override
  Future<Either<AppFailure, List<ChatMessage>>> conversation() =>
      Completer<Either<AppFailure, List<ChatMessage>>>().future;

  @override
  Stream<List<ChatMessage>> watch() => const Stream<List<ChatMessage>>.empty();

  @override
  Stream<bool> peerTyping() => const Stream<bool>.empty();

  @override
  Future<Either<AppFailure, Unit>> send(String body, {String? clientToken}) async =>
      const Right(unit);

  @override
  Future<Either<AppFailure, Unit>> sendAttachment(ChatAttachment attachment,
          {String? clientToken, void Function(double progress)? onProgress}) async =>
      const Right(unit);

  @override
  Future<Either<AppFailure, Unit>> deleteMessage(String messageId,
          {required bool forEveryone}) async =>
      const Right(unit);

  @override
  Future<Either<AppFailure, Unit>> setTyping(bool typing) async =>
      const Right(unit);
}

ChatThreadCubit _emptyChat() => ChatThreadCubit(load: LoadConversation(_EmptyChat()));

ChatThreadCubit _loadingChat() => ChatThreadCubit(load: LoadConversation(_NeverChat()));

/// A read that never answers: the screen stays in its loading state.
class _NeverProgress implements ProgressRepository {
  @override
  Future<ProgressSummary> load() => Completer<ProgressSummary>().future;
}

/// A read that answers with nothing: the screen shows its empty state.
class _NothingProgress implements ProgressRepository {
  @override
  Future<ProgressSummary> load() async => ProgressSummary.empty;
}

ProgressCubit _loadingProgress() =>
    ProgressCubit(LoadProgress(_NeverProgress()));

ProgressCubit _emptyProgress() =>
    ProgressCubit(LoadProgress(_NothingProgress()));

class _NeverHome implements HomeRepository {
  @override
  Future<HomeOverview> load({required DateTime today}) =>
      Completer<HomeOverview>().future;
}

/// The server answered, and there is no programme on the account.
class _NothingHome implements HomeRepository {
  @override
  Future<HomeOverview> load({required DateTime today}) =>
      throw StateError('no overview in this fixture');
}

class _NeverPlan implements WeekPlanRepository {
  @override
  Future<WeekPlan?> current({required DateTime today}) =>
      Completer<WeekPlan?>().future;
}

class _NothingPlan implements WeekPlanRepository {
  @override
  Future<WeekPlan?> current({required DateTime today}) async => null;
}

HomeCubit _loadingHome() => HomeCubit(LoadHomeOverview(_NeverHome()));

HomeCubit _nothingHome() => HomeCubit(LoadHomeOverview(_NothingHome()));

WeekPlanCubit _loadingPlan() => WeekPlanCubit(LoadWeekPlan(_NeverPlan()));

WeekPlanCubit _nothingPlan() => WeekPlanCubit(LoadWeekPlan(_NothingPlan()));