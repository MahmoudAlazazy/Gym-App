import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/error/app_exception.dart';
import 'package:gym_app/features/home/domain/entities/home_overview.dart';
import 'package:gym_app/features/home/domain/repositories/home_repository.dart';
import 'package:gym_app/features/home/domain/usecases/load_home_overview.dart';
import 'package:gym_app/features/home/presentation/home_controller.dart';
import 'package:gym_app/features/home/presentation/screens/home_screen.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

/// A home screen whose read failed must say so. An empty week means "nothing
/// today"; a failed read means the app never reached the server, and the two
/// must not look the same.
class _Failing implements HomeRepository {
  @override
  Future<HomeOverview> load({required DateTime today}) async =>
      throw const AppException('offline', code: 'network');
}

void main() {
  testWidgets('a failed home read says so instead of showing an empty day',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    final controller = HomeController(LoadHomeOverview(_Failing()));
    await controller.load();
    expect(controller.failure, isNotNull);

    await tester.pumpWidget(MaterialApp(
      locale: const Locale('en'),
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: HomeScreen(controller: controller),
    ));
    await tester.pumpAndSettle();

    final t = AppLocalizations.of(tester.element(find.byType(HomeScreen)));
    expect(find.text(t.loadErrorTitle), findsOneWidget);
    expect(find.text(t.retry), findsOneWidget);
  });
}
