import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/features/home/data/api_water_repository.dart';
import 'package:gym_app/features/home/domain/water_day.dart';
import 'package:gym_app/features/home/presentation/widgets/water_tracker.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';
import 'package:gym_app/features/home/domain/repositories/water_repository.dart';
import 'package:gym_app/features/home/domain/usecases/water_usecases.dart';
import 'package:gym_app/features/home/presentation/water_cubit.dart';

/// The API, without a network: it records what it was asked to save.
class _Water implements ApiWaterRepository {
  _Water(this.cups, {this.fails = false});
  int cups;
  bool fails;
  final List<int> writes = [];

  @override
  Future<WaterDay> read() async =>
      WaterDay(day: '2026-12-16', cups: cups, goal: 8);

  @override
  Future<WaterDay> setCups(int value) async {
    if (fails) throw StateError('offline');
    writes.add(value);
    cups = value;
    return WaterDay(day: '2026-12-16', cups: value, goal: 8);
  }
}

Future<void> _pump(WidgetTester tester, _Water water,
    {Locale locale = const Locale('en')}) async {
  await tester.pumpWidget(MaterialApp(
    locale: locale,
    supportedLocales: const [Locale('en'), Locale('ar')],
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    home: Scaffold(body: WaterTrackerCard(controller: _cubit(water))),
  ));
  await tester.pumpAndSettle();
}

int _filled() => find
    .byWidgetPredicate((widget) => widget is WaterCup && widget.filled)
    .evaluate()
    .length;

void main() {
  testWidgets('it draws the cups the server reports', (tester) async {
    await _pump(tester, _Water(3));
    expect(_filled(), 3);
    expect(find.text('3 / 8'), findsOneWidget);
  });

  testWidgets('a tap on an empty cup fills up to it and saves the count',
      (tester) async {
    final water = _Water(3);
    await _pump(tester, water);
    await tester.tap(find.byType(WaterCup).at(4));
    await tester.pumpAndSettle();
    expect(water.writes, [5]);
    expect(_filled(), 5);
    expect(find.text('5 / 8'), findsOneWidget);
  });

  testWidgets('a tap on a full cup empties back to it', (tester) async {
    final water = _Water(5);
    await _pump(tester, water);
    await tester.tap(find.byType(WaterCup).at(2));
    await tester.pumpAndSettle();
    expect(water.writes, [2]);
    expect(_filled(), 2);
  });

  testWidgets('a save that fails puts the count back and says so',
      (tester) async {
    final water = _Water(3, fails: true);
    await _pump(tester, water);
    await tester.tap(find.byType(WaterCup).at(5));
    await tester.pumpAndSettle();
    expect(_filled(), 3,
        reason: 'a cup that never saved must not stay drawn as drunk');
    expect(find.textContaining('Could not save'), findsOneWidget);
  });

  testWidgets('the goal is marked when the last cup is filled', (tester) async {
    await _pump(tester, _Water(8));
    expect(_filled(), 8);
    expect(find.text('goal reached'), findsOneWidget);
  });

  testWidgets('the card speaks Arabic where the app does', (tester) async {
    await _pump(tester, _Water(2), locale: const Locale('ar'));
    expect(find.text('كوب مياه'), findsOneWidget);
    expect(_filled(), 2);
  });
}

/// The card's cubit over a fake, so a capture exercises the same path the app
/// has: use cases on top of the repository.
WaterCubit _cubit(WaterRepository repository) => WaterCubit(
      read: ReadWaterDay(repository),
      setCups: SetWaterCups(repository),
    );
