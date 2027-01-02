// Captures of the real programs screen and its real filter sheet, not mockups:
// the widgets the app ships, fed by a fake catalogue.
//
//   flutter test --no-pub tool/programs_live_capture_test.dart --update-goldens
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/ui/theme/app_theme.dart';
import 'package:gym_app/features/programs/domain/entities/program_summary.dart';
import 'package:gym_app/features/programs/domain/repositories/program_catalogue_repository.dart';
import 'package:gym_app/features/programs/domain/usecases/browse_programs.dart';
import 'package:gym_app/features/programs/presentation/screens/programs_screen.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

import '../test/support/material_icon_font.dart';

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
  final iconFile = materialIconFont();
  if (iconFile != null) {
    final bytes = await iconFile.readAsBytes();
    final loader = FontLoader('MaterialIcons')
      ..addFont(Future.value(ByteData.view(bytes.buffer)));
    await loader.load();
  }
}

ProgramSummary _p(String id, String split, int routines,
        {String? level, String? equipment, String? goal, List<String> muscles = const []}) =>
    ProgramSummary(
      id: id,
      split: split,
      title: split,
      routineCount: routines,
      level: level,
      goal: goal,
      equipment: equipment,
      muscles: muscles,
    );

const _split = ['chest', 'back', 'upper legs'];
const _full = ['full body'];

final _rows = [
  _p('p01', 'Push/Pull/Legs', 3, level: 'beginner', equipment: 'gym', muscles: _split),
  _p('p02', 'Full-Body', 3, level: 'intermediate', equipment: 'gym', muscles: _full),
  _p('p03', 'Push/Pull/Legs', 3, level: 'intermediate', equipment: 'gym', muscles: _split),
  _p('p04', 'Full-Body', 3, level: 'beginner', equipment: 'none', muscles: _full),
  _p('p05', 'Full-Body', 3, level: 'beginner', equipment: 'dumbbell', muscles: _full),
  _p('p06', 'Upper/Lower', 2, level: 'beginner', equipment: 'dumbbell', muscles: _split),
  _p('p07', 'Push/Pull/Legs', 3, level: 'beginner', equipment: 'dumbbell', muscles: _split),
  _p('p08', 'Full-Body', 3, level: 'beginner', equipment: 'gym', muscles: _full),
  _p('p09', 'Upper/Lower', 2, level: 'beginner', equipment: 'gym', muscles: _split),
  _p('p10', '5×5', 2, level: 'beginner', muscles: _full),
  _p('p11', 'Full-Body', 3, level: 'intermediate', equipment: 'none', muscles: _full),
  _p('p12', 'Push/Pull/Legs', 3, level: 'intermediate', equipment: 'none', muscles: _split),
  _p('p13', 'Full-Body', 3, level: 'intermediate', equipment: 'dumbbell', muscles: _full),
  _p('p14', 'Upper/Lower', 4, level: 'intermediate', equipment: 'dumbbell', muscles: _split),
  _p('p15', 'Push/Pull/Legs', 3, level: 'intermediate', equipment: 'dumbbell', muscles: _split),
  _p('p16', 'Upper/Lower', 4, level: 'intermediate', equipment: 'gym', muscles: _split),
  _p('p17', 'PHUL', 4, equipment: 'gym', muscles: _split),
  _p('p18', 'Madcow 5×5', 3, muscles: _full),
  _p('p19', 'Full-Body', 3, level: 'advanced', equipment: 'none', muscles: _full),
  _p('p20', 'Full-Body', 4, level: 'advanced', equipment: 'dumbbell', muscles: _full),
  _p('p21', 'Upper/Lower', 6, level: 'advanced', equipment: 'dumbbell', muscles: _split),
  _p('p22', 'Push/Pull/Legs', 6, level: 'advanced', equipment: 'dumbbell', muscles: _split),
  _p('p23', 'Full-Body', 5, level: 'advanced', equipment: 'gym', muscles: _full),
  _p('p24', 'Push/Pull/Legs', 6, level: 'advanced', equipment: 'gym', muscles: _split),
  _p('p25', 'Upper/Lower', 6, level: 'advanced', equipment: 'gym', muscles: _split),
  _p('p26', 'PHUL', 6, equipment: 'gym', muscles: _split),
];

class _Catalogue implements ProgramCatalogueRepository {
  @override
  Future<ProgramPage> browse({
    String query = '',
    String? level,
    String? equipment,
    String? goal,
    int page = 1,
    int limit = 50,
  }) async {
    final matched = _rows
        .where((r) =>
            (level == null || r.level == level) &&
            (equipment == null || r.equipment == equipment))
        .toList();
    return ProgramPage(
        items: matched.take(limit).toList(),
        total: matched.length,
        hasMore: matched.length > limit);
  }
}

Future<void> _shoot(WidgetTester tester, String name, Size physical,
    Future<void> Function() act,
    {Locale locale = const Locale('ar')}) async {
  tester.view.physicalSize = physical;
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: AppTheme.dark,
    locale: locale,
    supportedLocales: const [Locale('en'), Locale('ar')],
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    home: ProgramsScreen(browse: BrowsePrograms(_Catalogue())),
  ));
  await tester.pumpAndSettle();
  await act();
  await tester.pumpAndSettle();
  await expectLater(
      find.byType(MaterialApp), matchesGoldenFile('mockups/$name.png'));
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(minutes: 2));
}

void main() {
  // The shots below are his programs layout: the filter row, three cards, the
  // show-all button and the routines grid, then the sheet with its three groups.
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    HttpOverrides.global = null;
    await _loadFonts();
  });

  testWidgets('programs list, the real screen', (tester) async {
    await _shoot(tester, 'programs-live-list', const Size(1080, 3400), () async {});
  });

  testWidgets('programs filter sheet, the real one', (tester) async {
    await _shoot(tester, 'programs-live-sheet', const Size(1080, 2400), () async {
      await tester.tap(find.text('الفلتر'));
    });
  });

  testWidgets('programs filter sheet in English', (tester) async {
    await _shoot(tester, 'programs-live-sheet-en', const Size(1080, 2400),
        () async {
      await tester.tap(find.text('Filter'));
    }, locale: const Locale('en'));
  });
}
