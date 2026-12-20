import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/error/app_exception.dart';
import 'package:gym_app/core/ui/theme/app_theme.dart';
import 'package:gym_app/features/plan/domain/entities/week_plan.dart';
import 'package:gym_app/features/plan/domain/repositories/week_plan_repository.dart';
import 'package:gym_app/features/plan/domain/usecases/load_week_plan.dart';
import 'package:gym_app/features/plan/presentation/screens/your_plan_screen.dart';
import 'package:gym_app/features/plan/presentation/week_plan_cubit.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

/// A plan screen whose read failed must say so. The screen used to fall back to
/// the sample week, which showed made-up sessions as if they were his own.
class _Failing implements WeekPlanRepository {
  @override
  Future<WeekPlan?> current({required DateTime today}) async =>
      throw const AppException('offline', code: 'network');
}

/// The real fonts, so a row is measured the way a phone measures it. Without
/// them every glyph is a square and long labels overflow in the test only.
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
}

void main() {
  setUpAll(_loadFonts);

  testWidgets('a failed plan read says so instead of showing the sample week',
      (tester) async {
    tester.view.physicalSize = const Size(672, 1456);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    final controller = WeekPlanCubit(LoadWeekPlan(_Failing()));
    await controller.load();
    expect(controller.state.failure, isNotNull);
    expect(controller.state.plan, isNull);

    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.dark,
      locale: const Locale('en'),
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: YourPlanScreen(controller: controller),
    ));
    await tester.pumpAndSettle();

    final t = AppLocalizations.of(tester.element(find.byType(YourPlanScreen)));
    expect(find.text(t.loadErrorTitle), findsOneWidget);
    expect(find.text(t.retry), findsOneWidget);
  });
}
