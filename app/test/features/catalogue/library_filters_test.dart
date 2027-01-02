// The library's three filters: the search, the muscle chip and the equipment
// sheet. Each has to reach the catalogue, and all three have to hold at once.
//
// The repository is faked and records every call, so the assertions are about
// what the screen asked for, not about how the screen looks.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/ui/theme/app_theme.dart';
import 'package:gym_app/features/catalogue/domain/entities/catalogue_exercise.dart';
import 'package:gym_app/features/catalogue/domain/entities/catalogue_filters.dart';
import 'package:gym_app/features/catalogue/domain/repositories/catalogue_repository.dart';
import 'package:gym_app/features/catalogue/domain/usecases/browse_catalogue.dart';
import 'package:gym_app/features/catalogue/domain/usecases/load_catalogue_filters.dart';
import 'package:gym_app/features/catalogue/presentation/screens/all_exercises_screen.dart';
import 'package:gym_app/features/catalogue/presentation/screens/exercise_browse_screen.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

class _Repo implements CatalogueRepository {
  _Repo(this.rows);

  final List<CatalogueExercise> rows;
  final List<Map<String, Object?>> calls = [];

  @override
  Future<List<CatalogueExercise>> browse({
    String query = '',
    String? bodyPart,
    String? equipment,
    String? target,
    int limit = 50,
    int page = 1,
  }) async {
    calls.add({
      'query': query,
      'bodyPart': bodyPart,
      'equipment': equipment,
      'target': target,
    });
    final q = query.trim().toLowerCase();
    return rows.where((e) {
      final byText = q.isEmpty ||
          e.name.toLowerCase().contains(q) ||
          (e.nameAr ?? '').toLowerCase().contains(q);
      final byPart = bodyPart == null || e.bodyPart == bodyPart;
      final byTarget = target == null || e.targetMuscle == target;
      final byKit = equipment == null || e.equipment == equipment;
      return byText && byPart && byTarget && byKit;
    }).toList();
  }

  @override
  Future<CatalogueExercise?> byId(String id) async {
    for (final row in rows) {
      if (row.id == id) return row;
    }
    return null;
  }

  @override
  Future<int> count(
      {String query = '',
      String? bodyPart,
      String? equipment,
      String? target}) async =>
      (await browse(query: query, bodyPart: bodyPart, equipment: equipment))
          .length;

  @override
  Future<CatalogueFilters> filters() async => const CatalogueFilters(
        bodyParts: ['back', 'chest', 'upper legs'],
        equipment: ['barbell', 'body weight', 'dumbbell'],
        targetMuscles: ['lats', 'pectorals'],
      );
}

CatalogueExercise _row(
        String id, String name, String part, String kit, String target) =>
    CatalogueExercise(
        id: id,
        name: name,
        bodyPart: part,
        equipment: kit,
        targetMuscle: target);

final _rows = [
  _row('1', 'barbell bench press', 'chest', 'barbell', 'pectorals'),
  _row('2', 'dumbbell fly', 'chest', 'dumbbell', 'pectorals'),
  _row('3', 'cable crossover', 'chest', 'barbell', 'pectorals'),
  _row('4', 'pull up', 'back', 'body weight', 'lats'),
  _row('5', 'barbell row', 'back', 'barbell', 'lats'),
  _row('6', 'squat', 'upper legs', 'barbell', 'quads'),
];

Future<void> _pump(WidgetTester tester, Widget child) async {
  // The sheets are tall: the default 800x600 surface puts their lower tiles
  // outside the tree, and a tap there would miss. A phone-shaped surface keeps
  // the whole sheet on screen.
  tester.view.physicalSize = const Size(800, 1600);
  tester.view.devicePixelRatio = 1.0;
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

/// A chip in the filter row. The row is the first list on the page, and a card
/// can carry the same words, so the search stays inside it.
Finder _chip(String label) => find.descendant(
      of: find.byType(ListView).first,
      matching: find.text(label),
    );

/// A row inside an open sheet.
Finder _option(String label) =>
    find.descendant(of: find.byType(ListTile), matching: find.text(label));

Future<void> _tap(WidgetTester tester, Finder finder, String what) async {
  expect(finder, findsWidgets, reason: 'nothing on screen offers "$what"');
  await tester.ensureVisible(finder.first);
  await tester.pumpAndSettle();
  await tester.tap(finder.first);
  await tester.pumpAndSettle();
}

void main() {
  group('the library', () {
    late _Repo repo;
    late List<Map<String, Object?>> calls;

    Future<void> open(WidgetTester tester) async {
      repo = _Repo(_rows);
      await _pump(
        tester,
        AllExercisesScreen(
          browse: BrowseCatalogue(repo),
          filterValues: LoadCatalogueFilters(repo),
        ),
      );
      calls = repo.calls;
    }

    testWidgets('asks for the whole catalogue on open', (tester) async {
      await open(tester);
      expect(calls, hasLength(1));
      expect(calls.single['query'], '');
      expect(calls.single['bodyPart'], isNull);
      expect(calls.single['equipment'], isNull);
      expect(calls.single['target'], isNull);
    });

    testWidgets('the equipment sheet lists the catalogue\'s own values',
        (tester) async {
      await open(tester);
      await _tap(tester, _chip('الأدوات'), 'الأدوات');
      // The three codes the catalogue counts, in the reader's words. The keys
      // are the tiles' own: a card behind the sheet can carry the same words.
      expect(find.byKey(const ValueKey('filter-tile-barbell')), findsOneWidget);
      expect(find.byKey(const ValueKey('filter-tile-dumbbell')), findsOneWidget);
      expect(find.byKey(const ValueKey('filter-tile-body weight')), findsOneWidget);
      // The sheet carries the count button, not a bare list.
      expect(find.byKey(const ValueKey('filter-count')), findsOneWidget);
    });

    testWidgets('equipment narrows the list on its own', (tester) async {
      await open(tester);
      await _tap(tester, _chip('الأدوات'), 'الأدوات');
      await _tap(
          tester, find.byKey(const ValueKey('filter-tile-dumbbell')), 'دمبل');
      await _tap(tester, find.byKey(const ValueKey('filter-count')), 'عرض');

      expect(calls.last['equipment'], 'dumbbell');
      expect(calls.last['query'], '');
      expect(calls.last['bodyPart'], isNull);
      expect(calls.last['target'], isNull);
      // Only the dumbbell row is left on screen.
      expect(find.text('dumbbell fly'), findsOneWidget);
      expect(find.text('barbell bench press'), findsNothing);
    });

    testWidgets('search, muscle and equipment all hold at once',
        (tester) async {
      await open(tester);
      await _tap(tester, _chip('المجموعة العضلية'), 'المجموعة العضلية');
      await _tap(
          tester, find.byKey(const ValueKey('filter-tile-pectorals')), 'الصدر');
      await _tap(tester, find.byKey(const ValueKey('filter-count')), 'عرض');

      await _tap(tester, _chip('الأدوات'), 'الأدوات');
      await _tap(
          tester, find.byKey(const ValueKey('filter-tile-barbell')), 'بار');
      await _tap(tester, find.byKey(const ValueKey('filter-count')), 'عرض');

      await tester.enterText(find.byType(TextField), 'press');
      await tester.pumpAndSettle();

      expect(calls.last['query'], 'press');
      expect(calls.last['target'], 'pectorals');
      expect(calls.last['equipment'], 'barbell');
    });

    testWidgets('the all chip clears the muscle and the equipment',
        (tester) async {
      await open(tester);
      await _tap(tester, _chip('المجموعة العضلية'), 'المجموعة العضلية');
      await _tap(
          tester, find.byKey(const ValueKey('filter-tile-pectorals')), 'الصدر');
      await _tap(tester, find.byKey(const ValueKey('filter-count')), 'عرض');
      await _tap(tester, _chip('الأدوات'), 'الأدوات');
      await _tap(
          tester, find.byKey(const ValueKey('filter-tile-barbell')), 'بار');
      await _tap(tester, find.byKey(const ValueKey('filter-count')), 'عرض');
      expect(calls.last['equipment'], 'barbell');
      expect(calls.last['target'], 'pectorals');

      await _tap(tester, _chip('الكل'), 'الكل');
      expect(calls.last['target'], isNull);
      expect(calls.last['equipment'], isNull);
    });

    testWidgets('the muscle sheet groups his three headings and keeps the kit',
        (tester) async {
      await open(tester);
      await _tap(tester, _chip('الأدوات'), 'الأدوات');
      await _tap(
          tester, find.byKey(const ValueKey('filter-tile-barbell')), 'بار');
      await _tap(tester, find.byKey(const ValueKey('filter-count')), 'عرض');

      await _tap(tester, _chip('المجموعة العضلية'), 'المجموعة العضلية');
      expect(find.text('الجزء العلوي'), findsOneWidget);
      expect(find.text('الجزء السفلي'), findsOneWidget);
      // A tile from the top group, so the sheet does not have to be scrolled:
      // the groups below the fold are not built until they are reached.
      await _tap(
          tester, find.byKey(const ValueKey('filter-tile-pectorals')), 'الصدر');
      await _tap(tester, find.byKey(const ValueKey('filter-count')), 'عرض');

      expect(calls.last['target'], 'pectorals');
      expect(calls.last['equipment'], 'barbell');
    });
  });

  group('the browse screen behind the profile menu', () {
    testWidgets('both sheets list real values and filter', (tester) async {
      final repo = _Repo(_rows);
      await _pump(
        tester,
        ExerciseBrowseScreen(
          browse: BrowseCatalogue(repo),
          filters: LoadCatalogueFilters(repo),
        ),
      );

      await _tap(tester, _chip('الأدوات'), 'الأدوات');
      expect(_option('بار'), findsOneWidget);
      expect(_option('دمبل'), findsOneWidget);
      await _tap(tester, _option('دمبل'), 'دمبل');
      expect(repo.calls.last['equipment'], 'dumbbell');

      await _tap(tester, _chip('منطقة الجسم'), 'منطقة الجسم');
      expect(_option('الصدر'), findsOneWidget);
      await _tap(tester, _option('الظهر'), 'الظهر');
      expect(repo.calls.last['bodyPart'], 'back');
      expect(repo.calls.last['equipment'], 'dumbbell');
    });
  });
}
