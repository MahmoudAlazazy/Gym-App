import 'package:fit_club_coach/core/demo/demo_backend.dart';
import 'package:fit_club_coach/core/di/app_scope.dart';
import 'package:fit_club_coach/core/session/coach_gate.dart';
import 'package:fit_club_coach/core/ui/theme/app_theme.dart';
import 'package:fit_club_coach/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'support/frozen_clock.dart';

/// The coach's journey, driven the way a person drives it: real taps, real
/// typing, real writes into the demo backend.
///
/// This is the QA pass. It does not poke at controllers; it presses the buttons
/// a coach presses and then reads what the screen says, so a screen that looks
/// right but cannot be used fails here.
final DateTime _now = DateTime(2026, 12, 14, 18, 30);

Widget _app(DemoBackend backend) => AppScope.demo(
      backend: backend,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.dark,
        locale: const Locale('ar'),
        supportedLocales: const [Locale('en'), Locale('ar')],
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: const CoachGate(),
      ),
    );

/// Opens the app and signs in the way a coach does.
///
/// Demo mode starts already signed in, so the first thing this does is sign out
/// through the profile screen: that exercises the sign-out path, and it means
/// the sign-in screen itself is covered rather than skipped.
Future<void> _signIn(WidgetTester tester) async {
  await tester.pumpAndSettle();
  if (find.text('إجمالي العملاء').evaluate().isNotEmpty) {
    await tester.tap(find.byKey(const ValueKey<String>('nav-4')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('خروج'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('خروج'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('خروج').last);
    await tester.pumpAndSettle();
  }
  expect(find.text('دخول الكوتش'), findsOneWidget, reason: 'signing out lands on sign-in');
  await tester.enterText(find.byType(TextField).at(0), 'coach@fitclub.app');
  await tester.enterText(find.byType(TextField).at(1), 'secret123');
  await tester.tap(find.text('دخول'));
  await tester.pumpAndSettle();
}

/// Types into the field carrying this key, wherever it sits on the screen.
Future<void> _type(WidgetTester tester, String key, String text) async {
  await tester.enterText(
    find
        .descendant(of: find.byKey(ValueKey<String>(key)), matching: find.byType(TextField))
        .first,
    text,
  );
}

Future<void> _openTab(WidgetTester tester, int index) async {
  await tester.tap(find.byKey(ValueKey<String>('nav-$index')));
  await tester.pumpAndSettle();
}

void main() {
  freezeClock();
  // The walkthrough runs once per install, before sign-in. These tests are
  // about what comes after it, so they start as a coach who has seen it.
  setUp(() => SharedPreferences.setMockInitialValues({'coach_walkthrough_seen': true}));

  testWidgets('sign in opens the coach dashboard with real counts', (tester) async {
    tester.view.physicalSize = const Size(672, 1456);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_app(DemoBackend(instant: true, at: _now)));
    await _signIn(tester);

    expect(find.text('إجمالي العملاء'), findsOneWidget);
    // Five active clients, one session today, three unread, eight meals: the
    // same rows the clients tab and the meal library show.
    expect(find.text('5'), findsWidgets);
    expect(find.text('البرامج النشطة'), findsOneWidget);
    expect(find.text('جلسات اليوم'), findsOneWidget);
    expect(find.text('ملخص اليوم'), findsOneWidget);
    expect(find.text('أحمد سيد'), findsOneWidget);
  });

  testWidgets('a client opens, and a session can be assigned to him', (tester) async {
    tester.view.physicalSize = const Size(672, 1456);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_app(DemoBackend(instant: true, at: _now)));
    await _signIn(tester);

    await _openTab(tester, 1);
    expect(find.text('العملاء'), findsWidgets);
    expect(find.text('محمود عبد الله'), findsOneWidget);

    await tester.tap(find.text('أحمد سيد'));
    await tester.pumpAndSettle();
    expect(find.text('من الاستبيان'), findsOneWidget);
    expect(find.text('تضخيم'), findsOneWidget);

    await tester.tap(find.text('إسناد جلسة'));
    await tester.pumpAndSettle();
    expect(find.text('إسناد لعميل'), findsOneWidget);
    await tester.tap(find.text('إسناد'));
    await tester.pumpAndSettle();
    expect(find.text('اتسندت للعميل'), findsOneWidget);
  });

  testWidgets('a message typed in the thread lands in the conversation', (tester) async {
    tester.view.physicalSize = const Size(672, 1456);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_app(DemoBackend(instant: true, at: _now)));
    await _signIn(tester);

    await _openTab(tester, 3);
    expect(find.text('الشات'), findsWidgets);
    await tester.tap(find.text('أحمد سيد').first);
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).last, 'شد حيلك النهاردة');
    // The send control is the red icon button at the end of the composer.
    await tester.tap(find.byIcon(Icons.send_rounded).last);
    await tester.pumpAndSettle();

    expect(find.text('شد حيلك النهاردة'), findsOneWidget,
        reason: 'the sent message is on screen');
  });

  testWidgets('a meal is saved and shows in the library', (tester) async {
    tester.view.physicalSize = const Size(672, 1456);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    final backend = DemoBackend(instant: true, at: _now);
    await tester.pumpWidget(_app(backend));
    await _signIn(tester);

    await _openTab(tester, 2);
    expect(find.text('مكتبة الوجبات'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.add).first);
    await tester.pumpAndSettle();
    expect(find.text('وجبة جديدة'), findsOneWidget);

    await _type(tester, 'meal-name-ar', 'أرز بالفراخ');
    await _type(tester, 'meal-name-en', 'Rice with chicken');
    await _type(tester, 'meal-kcal', '520');
    await tester.tap(find.text('حفظ'));
    await tester.pumpAndSettle();

    expect(find.text('الوجبة اتحفظت'), findsOneWidget);
    final saved = (await backend.loadMeals()).first;
    expect(saved.nameAr, 'أرز بالفراخ', reason: 'the meal reached the repository');
    expect(saved.kcal, 520);
    expect(find.text('أرز بالفراخ'), findsOneWidget,
        reason: 'the new meal is in the library list');
  });

  testWidgets('the food catalogue fills the numbers', (tester) async {
    tester.view.physicalSize = const Size(672, 1456);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_app(DemoBackend(instant: true, at: _now)));
    await _signIn(tester);

    await _openTab(tester, 2);
    await tester.tap(find.byIcon(Icons.add).first);
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('من كتالوج الأكل'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('من كتالوج الأكل'));
    await tester.pumpAndSettle();
    expect(find.text('كتالوج الأكل'), findsOneWidget, reason: 'the catalogue sheet opened');

    await tester.tap(find.text('حمص'));
    await tester.pumpAndSettle();

    final kcal = tester
        .widget<TextField>(find
            .descendant(
                of: find.byKey(const ValueKey<String>('meal-kcal')),
                matching: find.byType(TextField))
            .first)
        .controller!
        .text;
    expect(kcal, isNotEmpty, reason: 'the catalogue wrote the calories into the field');
  });

  testWidgets('a program day takes a session and saves', (tester) async {
    tester.view.physicalSize = const Size(672, 1456);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_app(DemoBackend(instant: true, at: _now)));
    await _signIn(tester);

    await tester.tap(find.text('برنامج جديد'));
    await tester.pumpAndSettle();
    expect(find.text('الأسابيع'), findsOneWidget);

    await _type(tester, 'program-title', 'برنامج تجريبي');
    // Tuesday of week 1 gets the Pull Day session.
    await tester.ensureVisible(find.byKey(const ValueKey<String>('day-2')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('day-2')));
    await tester.pumpAndSettle();
    expect(find.text('اختار جلسة'), findsOneWidget, reason: 'the session sheet opened');
    await tester.tap(find.text('Pull Day').last);
    await tester.pumpAndSettle();
    expect(find.text('Pull Day'), findsOneWidget);

    await tester.tap(find.text('حفظ'));
    await tester.pumpAndSettle();
    expect(find.text('البرنامج اتحفظ'), findsOneWidget);
  });

  testWidgets('a session is built with an exercise and saved', (tester) async {
    tester.view.physicalSize = const Size(672, 1456);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_app(DemoBackend(instant: true, at: _now)));
    await _signIn(tester);

    // Programs and sessions live behind the library card on the dashboard,
    // which now sits below the form-check card and can be off the first screen.
    // The dashboard is one vertical scroll view with a horizontal row inside
    // it; the page is the last of the two.
    await tester.scrollUntilVisible(find.text('البرامج والجلسات'), 200,
        scrollable: find.byType(Scrollable).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('البرامج والجلسات'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('الجلسات'));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.add).first);
    await tester.pumpAndSettle();
    expect(find.text('جلسة جديدة'), findsOneWidget);

    await _type(tester, 'session-title', 'جلسة ظهر');
    await tester.ensureVisible(find.byKey(const ValueKey<String>('add-exercise')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('add-exercise')));
    await tester.pumpAndSettle();
    await _type(tester, 'exercise-name', 'Barbell Row');
    await tester.tap(find.byKey(const ValueKey<String>('exercise-save')));
    await tester.pumpAndSettle();
    expect(find.text('Barbell Row'), findsOneWidget);

    await tester.tap(find.text('حفظ').last);
    await tester.pumpAndSettle();
    expect(find.text('الجلسة اتحفظت'), findsOneWidget);
  });

  testWidgets('the profile saves the coach his own numbers', (tester) async {
    tester.view.physicalSize = const Size(672, 1456);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_app(DemoBackend(instant: true, at: _now)));
    await _signIn(tester);

    await _openTab(tester, 4);
    expect(find.text('أحمد شوقي'), findsWidgets);

    await _type(tester, 'profile-name', 'مدرب قوة');
    await tester.ensureVisible(find.text('حفظ').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('حفظ').first);
    await tester.pumpAndSettle();
    expect(find.text('اتحفظ'), findsOneWidget);
  });
}
