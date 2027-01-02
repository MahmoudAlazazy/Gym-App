// Proof shots: one picture per recent client change, each with the change
// visible in the frame - the sheet open, a filter applied, a tick on a card,
// the list past its first page. The sheets are drawn in the app's dark theme
// with his white art plates, which is what these shots are here to show.
//
//   flutter test --no-pub --update-goldens tool/proof_capture_test.dart
//
// Every picture here is drawn from the code on this commit. What the runner
// cannot do is decode the catalogue's webp stills, so cards show their empty
// picture area; that is the renderer, not the screen.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/ui/theme/app_theme.dart';
import 'package:gym_app/features/catalogue/domain/entities/catalogue_exercise.dart';
import 'package:gym_app/features/catalogue/domain/entities/catalogue_filters.dart';
import 'package:gym_app/features/catalogue/domain/repositories/catalogue_repository.dart';
import 'package:gym_app/features/catalogue/domain/usecases/browse_catalogue.dart';
import 'package:gym_app/features/catalogue/domain/usecases/load_catalogue_filters.dart';
import 'package:gym_app/features/catalogue/presentation/screens/all_exercises_screen.dart';
import 'package:gym_app/features/catalogue/presentation/widgets/exercise_card.dart';
import 'package:gym_app/features/catalogue/presentation/widgets/exercise_filter_sheets.dart';
import 'package:gym_app/features/form_check/presentation/screens/form_check_screen.dart';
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
  for (final path in [
    '/workspace/flutter-sdk/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
    '/tmp/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
    '/opt/hostedtoolcache/flutter/stable-3.50.4-x64/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
  ]) {
    final iconFile = File(path);
    if (!iconFile.existsSync()) continue;
    final bytes = await iconFile.readAsBytes();
    await (FontLoader('MaterialIcons')
          ..addFont(Future.value(ByteData.view(bytes.buffer))))
        .load();
    break;
  }
}

Future<void> _pump(WidgetTester tester, Widget screen) async {
  tester.view.physicalSize = const Size(672, 1456);
  tester.view.devicePixelRatio = 2.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: AppTheme.dark,
    locale: const Locale('ar'),
    supportedLocales: const [Locale('en'), Locale('ar')],
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    home: screen,
  ));
  await tester.pumpAndSettle();
}

/// The sheet tiles draw from asset files, and a golden does not wait for an
/// image to decode on its own: without this the plates come out as empty white
/// circles. precacheImage inside runAsync decodes them for real.
Future<void> _precacheArt(WidgetTester tester) async {
  final context = tester.element(find.byType(MaterialApp));
  final assets = <String>{
    for (final group in [...muscleGroups, ...equipmentGroups])
      for (final option in group.options)
        if (option.asset.isNotEmpty) option.asset,
  };
  await tester.runAsync(() async {
    for (final asset in assets) {
      await precacheImage(AssetImage(asset), context);
    }
  });
  await tester.pumpAndSettle();
}

Future<void> _shoot(WidgetTester tester, String name) async {
  await expectLater(
      find.byType(MaterialApp), matchesGoldenFile('goldens/proof-$name.png'));
}

/// A catalogue with more than one page, honouring the body part the way the API
/// does, so a filtered shot is a real filtered answer and a scrolled shot is a
/// real second page.
class _Paged implements CatalogueRepository {
  static const List<String> _parts = ['chest', 'back', 'shoulders', 'waist'];

  List<CatalogueExercise> _rows({String? bodyPart, int limit = 40, int page = 1}) {
    final all = <CatalogueExercise>[
      for (var i = 0; i < 120; i++)
        CatalogueExercise(
          id: 'ex-$i',
          name: 'exercise ${i + 1}',
          nameAr: 'تمرين ${i + 1}',
          bodyPart: _parts[i % _parts.length],
          equipment: i.isEven ? 'barbell' : 'dumbbell',
          targetMuscle: _parts[i % _parts.length],
        ),
    ];
    final filtered =
        bodyPart == null ? all : all.where((r) => r.bodyPart == bodyPart).toList();
    final from = (page - 1) * limit;
    if (from >= filtered.length) return const [];
    final to = (from + limit).clamp(0, filtered.length);
    return filtered.sublist(from, to);
  }

  @override
  Future<List<CatalogueExercise>> browse({
    String query = '',
    String? bodyPart,
    String? equipment,
    String? target,
    int limit = 50,
    int page = 1,
  }) async =>
      _rows(bodyPart: bodyPart, limit: limit, page: page);

  @override
  Future<CatalogueExercise?> byId(String id) async => null;

  @override
  Future<int> count(
      {String query = '',
      String? bodyPart,
      String? equipment,
      String? target}) async =>
      _rows(bodyPart: bodyPart, limit: 500).length;

  @override
  Future<CatalogueFilters> filters() async => const CatalogueFilters(
        bodyParts: ['chest', 'back', 'shoulders', 'waist'],
        equipment: ['barbell', 'dumbbell'],
        targetMuscles: ['chest', 'back', 'shoulders', 'waist'],
      );
}

void main() {
  setUpAll(_loadFonts);

  testWidgets('01 the library with its chip row', (tester) async {
    final repo = _Paged();
    await _pump(
        tester,
        AllExercisesScreen(
            browse: BrowseCatalogue(repo),
            filterValues: LoadCatalogueFilters(repo)));
    await _shoot(tester, '01-library-chips');
  });

  testWidgets('02 the equipment sheet, open', (tester) async {
    final repo = _Paged();
    await _pump(
        tester,
        AllExercisesScreen(
            browse: BrowseCatalogue(repo),
            filterValues: LoadCatalogueFilters(repo)));
    await _precacheArt(tester);
    await tester.ensureVisible(find.byKey(const ValueKey('chip-equipment')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('chip-equipment')));
    await tester.pumpAndSettle();
    await _shoot(tester, '02-equipment-sheet');
  });

  testWidgets('03 a muscle filter applied', (tester) async {
    final repo = _Paged();
    await _pump(
        tester,
        AllExercisesScreen(
            browse: BrowseCatalogue(repo),
            filterValues: LoadCatalogueFilters(repo)));
    await _precacheArt(tester);
    await tester.tap(find.byKey(const ValueKey('chip-muscle')));
    await tester.pumpAndSettle();
    await _shoot(tester, '03-muscle-sheet');
    await tester.tap(find.byKey(const ValueKey('filter-tile-pectorals')));
    await tester.pumpAndSettle();
    await _shoot(tester, '04-muscle-sheet-count');
    await tester.tap(find.byKey(const ValueKey('filter-count')));
    await tester.pumpAndSettle();
    await _shoot(tester, '04b-muscle-applied');
  });

  testWidgets('05 past the first page', (tester) async {
    await _pump(tester, AllExercisesScreen(browse: BrowseCatalogue(_Paged())));
    for (var i = 0; i < 6; i++) {
      await tester.drag(find.byType(Scrollable).last, const Offset(0, -900));
      await tester.pumpAndSettle();
    }
    await _shoot(tester, '05-second-page');
  });

  testWidgets('06 the library as a picker, two ticked', (tester) async {
    await _pump(
        tester,
        AllExercisesScreen(
          browse: BrowseCatalogue(_Paged()),
          onDone: (_) {},
        ));
    await tester.tap(find.byType(ExerciseCard).first, warnIfMissed: false);
    await tester.pumpAndSettle();
    await _shoot(tester, '06-picker-ticks');
  });

  testWidgets('09 the form-check screen', (tester) async {
    await _pump(tester, const FormCheckScreen());
    await _shoot(tester, '09-form-check');
  });
}
