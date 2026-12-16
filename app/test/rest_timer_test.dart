import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/ui/theme/app_theme.dart';
import 'package:gym_app/features/workouts/presentation/screens/exercise_detail_screen.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

/// The rest button has to be a real timer: a countdown read from the clock, a
/// bell when it ends, and a skip that stops it. It used to count ticks, which
/// meant a locked screen or a trip to another app left it wrong.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late List<MethodCall> platformCalls;
  late DateTime now;

  setUp(() {
    platformCalls = [];
    now = DateTime(2026, 12, 16, 18, 30);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
      platformCalls.add(call);
      return null;
    });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null);
  });

  Future<void> pump(WidgetTester tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.dark,
      locale: const Locale('ar'),
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: ExerciseDetailScreen(
        name: 'Squat',
        sets: 3,
        reps: '10',
        restSeconds: 120,
        assignmentId: 'assignment-under-test',
        clock: () => now,
      ),
    ));
    await tester.pumpAndSettle();
  }

  bool rang() => platformCalls.any((call) =>
      call.method == 'SystemSound.play' || call.method == 'HapticFeedback.vibrate');

  testWidgets('the rest counts down from the clock and rings at zero',
      (tester) async {
    await pump(tester);
    expect(rang(), isFalse);

    // Ticking a set starts the rest.
    await tester.tap(find.text('2:00'));
    await tester.pump();
    expect(find.text('2:00'), findsOneWidget);

    now = now.add(const Duration(seconds: 45));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('1:15'), findsOneWidget);
    expect(rang(), isFalse);

    now = now.add(const Duration(seconds: 75));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump();
    expect(rang(), isTrue, reason: 'the bell rang when the rest ended');
    // The bell's second buzz is scheduled a moment later; let it land.
    await tester.pump(const Duration(seconds: 1));
    // The bar goes back to the length the next rest will take.
    expect(find.text('2:00'), findsOneWidget);
  });

  testWidgets('a rest that ends while the screen was away is still right',
      (tester) async {
    await pump(tester);
    await tester.tap(find.text('2:00'));
    await tester.pump();
    // The app was in the background: no ticks ran, but time passed.
    now = now.add(const Duration(seconds: 200));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump();
    expect(rang(), isTrue);
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('2:00'), findsOneWidget);
  });

  testWidgets('skip stops the countdown and the bell never rings',
      (tester) async {
    await pump(tester);
    await tester.tap(find.text('2:00'));
    await tester.pump();
    final l = AppLocalizations.of(tester.element(find.byType(ExerciseDetailScreen)));
    await tester.tap(find.text(l.skipRest));
    await tester.pump();
    now = now.add(const Duration(seconds: 200));
    await tester.pump(const Duration(milliseconds: 500));
    expect(rang(), isFalse);
  });

  testWidgets('plus fifteen lengthens the rest that is running', (tester) async {
    await pump(tester);
    await tester.tap(find.text('2:00'));
    await tester.pump();
    final l = AppLocalizations.of(tester.element(find.byType(ExerciseDetailScreen)));
    await tester.tap(find.text(l.restPlus));
    await tester.pump();
    expect(find.text('2:15'), findsOneWidget);
  });
}
