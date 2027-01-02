// The routine builder, drawn from the code on this commit: his header, the
// title field, and one card per exercise: still, name, his two chips - الراحة
// and ملاحظة - then the set table and its add-set row. The sets and reps chips
// he struck out are gone; the numbers live in the table.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/ui/theme/app_theme.dart';
import 'package:gym_app/features/workouts/data/datasources/api_own_workout_source.dart';
import 'package:gym_app/features/workouts/presentation/screens/own_plan_builder_screen.dart';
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

const List<OwnWorkoutItem> _items = [
  OwnWorkoutItem(
    name: 'barbell bench press',
    nameAr: 'بنش برس بالبار',
    sets: 4,
    repLow: 8,
    repHigh: 12,
    restSeconds: 90,
    weightKg: 40,
  ),
  OwnWorkoutItem(
    name: 'dumbbell curl',
    nameAr: 'بايسبس كيرل بالدمبل',
    sets: 3,
    repLow: 10,
    repHigh: 12,
    restSeconds: 60,
    weightKg: 12,
  ),
];

void main() {
  setUpAll(_loadFonts);

  testWidgets('the routine builder, the real screen', (tester) async {
    tester.view.physicalSize = const Size(1080, 2200);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      locale: const Locale('ar'),
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: const OwnPlanBuilderScreen(
        initialTitle: 'يوم الدفع',
        initialItems: _items,
      ),
    ));
    await tester.pumpAndSettle();
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/routine-builder-ar.png'));
  });
}
