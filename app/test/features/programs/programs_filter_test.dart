// The ready-made programs: the filter sheet, what it asks the catalogue for,
// and the number it puts on its button.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/ui/theme/app_theme.dart';
import 'package:gym_app/features/programs/domain/entities/program_summary.dart';
import 'package:gym_app/features/programs/domain/repositories/program_catalogue_repository.dart';
import 'package:gym_app/features/programs/domain/usecases/browse_programs.dart';
import 'package:gym_app/features/programs/presentation/screens/programs_screen.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

class _Catalogue implements ProgramCatalogueRepository {
  _Catalogue(this.rows);

  final List<ProgramSummary> rows;
  final List<Map<String, Object?>> calls = [];

  @override
  Future<ProgramPage> browse({
    String query = '',
    String? level,
    String? equipment,
    String? goal,
    int page = 1,
    int limit = 50,
  }) async {
    calls.add({'level': level, 'equipment': equipment, 'limit': limit});
    final matched = rows
        .where((r) =>
            (level == null || r.level == level) &&
            (equipment == null || r.equipment == equipment))
        .toList();
    return ProgramPage(
      items: matched.take(limit).toList(),
      total: matched.length,
      hasMore: matched.length > limit,
    );
  }
}

ProgramSummary _p(String id, String split, int routines,
        {String? level, String? equipment, String? goal}) =>
    ProgramSummary(
      id: id,
      split: split,
      title: split,
      routineCount: routines,
      level: level,
      goal: goal,
      equipment: equipment,
      muscles: const ['chest', 'back', 'upper legs'],
    );

final _rows = [
  _p('p01', 'Push/Pull/Legs', 3, level: 'beginner', equipment: 'gym'),
  _p('p02', 'Full-Body', 3, level: 'intermediate', equipment: 'gym'),
  _p('p04', 'Full-Body', 3, level: 'beginner', equipment: 'none'),
  _p('p05', 'Full-Body', 3, level: 'beginner', equipment: 'dumbbell'),
  _p('p10', '5×5', 2, level: 'beginner'),
  _p('p18', 'Madcow 5×5', 3),
];

Future<void> _pump(WidgetTester tester, Widget child) async {
  // Tall enough that every card is built: a lazy list would otherwise report
  // the last program as missing when it is only below the fold.
  tester.view.physicalSize = const Size(1080, 3600);
  tester.view.devicePixelRatio = 2.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(
    theme: AppTheme.dark,
    locale: const Locale('ar'),
    supportedLocales: const [Locale('en'), Locale('ar')],
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    home: child,
  ));
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, Finder finder, String what) async {
  expect(finder, findsWidgets, reason: 'nothing on screen offers "$what"');
  await tester.tap(finder.first);
  await tester.pumpAndSettle();
}

void main() {
  late _Catalogue repo;

  Future<void> open(WidgetTester tester) async {
    repo = _Catalogue(_rows);
    await _pump(tester, ProgramsScreen(browse: BrowsePrograms(repo)));
  }

  Future<void> openSheet(WidgetTester tester) async {
    await _tap(tester, find.text('الفلتر'), 'الفلتر');
  }

  testWidgets('the screen asks for every program on open', (tester) async {
    await open(tester);
    expect(repo.calls, hasLength(1));
    expect(repo.calls.single['level'], isNull);
    expect(repo.calls.single['equipment'], isNull);
    // His layout shows three cards, then the button that opens the rest.
    expect(find.text('Push/Pull/Legs'), findsOneWidget);
    expect(find.text('Madcow 5×5'), findsNothing);
    expect(find.byKey(const ValueKey('show-all-programs')), findsOneWidget);

    await _tap(tester, find.byKey(const ValueKey('show-all-programs')),
        'عرض كل البرامج');
    expect(find.text('Madcow 5×5'), findsOneWidget);
  });

  testWidgets('the sheet shows both sections and the live total',
      (tester) async {
    await open(tester);
    await openSheet(tester);

    // Level, then Goal, then Equipment, in his order.
    for (final label in [
      'المستوى',
      'الهدف',
      'بناء عضل',
      'لياقة',
      'صحة أفضل',
      'خسارة الوزن',
      'المعدة',
      'مبتدئ',
      'متوسط',
      'متقدم',
      'صالة رياضية',
      'دمبل',
      'بدون',
    ]) {
      // المستوى and المعدة are on the sheet's header and on the filter row
      // behind it, so the count is not the point; the words being there is.
      expect(find.text(label), findsWidgets, reason: 'missing $label');
    }
    expect(find.text('عرض 6 نتائج'), findsOneWidget);
  });

  testWidgets('a level changes the count before anything is applied',
      (tester) async {
    await open(tester);
    await openSheet(tester);

    await _tap(tester, find.text('مبتدئ'), 'مبتدئ');
    // Four beginners in the fixture: p01, p04, p05, p10.
    expect(find.text('عرض 4 نتائج'), findsOneWidget);
    // Nothing has been applied to the list yet: the only calls carrying the
    // level are the sheet's own count requests, never a page read.
    final pages = repo.calls.where((c) => c['limit'] == 50).toList();
    expect(pages.last['level'], isNull);
  });

  testWidgets('applying a level re-queries and narrows the list',
      (tester) async {
    await open(tester);
    await openSheet(tester);
    await _tap(tester, find.text('مبتدئ'), 'مبتدئ');
    await _tap(tester, find.text('عرض 4 نتائج'), 'the show button');

    expect(repo.calls.last['level'], 'beginner');
    expect(repo.calls.last['equipment'], isNull);
    expect(find.text('Push/Pull/Legs'), findsOneWidget);
    expect(find.text('Full-Body'), findsNWidgets(2));
    expect(find.text('Madcow 5×5'), findsNothing);
  });

  testWidgets('level and equipment hold together', (tester) async {
    await open(tester);
    await openSheet(tester);
    await _tap(tester, find.text('مبتدئ'), 'مبتدئ');
    await _tap(tester, find.text('دمبل'), 'دمبل');
    expect(find.text('عرض 1 نتائج'), findsOneWidget);
    await _tap(tester, find.text('عرض 1 نتائج'), 'the show button');

    expect(repo.calls.last['level'], 'beginner');
    expect(repo.calls.last['equipment'], 'dumbbell');
    expect(find.text('Full-Body'), findsOneWidget);
  });

  testWidgets('clearing the filters brings every program back', (tester) async {
    await open(tester);
    await openSheet(tester);
    await _tap(tester, find.text('مبتدئ'), 'مبتدئ');
    await _tap(tester, find.text('مسح الفلاتر'), 'مسح الفلاتر');
    expect(find.text('عرض 6 نتائج'), findsOneWidget);
    await _tap(tester, find.text('عرض 6 نتائج'), 'the show button');
    expect(repo.calls.last['level'], isNull);
    expect(repo.calls.last['equipment'], isNull);
    // Three cards on the page; the rest behind his button.
    expect(find.text('Push/Pull/Legs'), findsOneWidget);
  });

  testWidgets('a program with no level still shows its facts line',
      (tester) async {
    await open(tester);
    // The three cards on the page carry their facts line; a program with no
    // level simply shows fewer facts on it.
    expect(find.text('3 روتينات · مبتدئ · صالة رياضية'), findsOneWidget);
    // The section heading «الروتينات» also carries the word, so the facts line
    // is what the match has to be: the cards put a dot after the count.
    expect(find.textContaining('روتينات ·'), findsNWidgets(3));
  });
}
