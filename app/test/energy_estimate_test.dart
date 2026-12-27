// The calorie estimate: openGym's formula, on the data this app actually has.
import 'package:flutter_test/flutter_test.dart';

import 'package:gym_app/features/home/domain/energy_estimate.dart';

void main() {
  test('an hour of strength work at 75 kg is four METs of active energy', () {
    final kcal = estimateKcal(
      bodyKg: 75,
      window: const Duration(hours: 1),
      sets: const [
        SetEffort(met: 5),
        SetEffort(met: 5),
        SetEffort(met: 5),
        SetEffort(met: 5),
      ],
    );
    // (5 - 1) * 75 * 1 hour
    expect(kcal, 300);
  });

  test('how hard it felt moves the number the way openGym moves it', () {
    final easy = estimateKcal(
      bodyKg: 75,
      window: const Duration(hours: 1),
      sets: const [SetEffort(met: 5, rpe: 5)],
    );
    final hard = estimateKcal(
      bodyKg: 75,
      window: const Duration(hours: 1),
      sets: const [SetEffort(met: 5, rpe: 10)],
    );
    expect(easy, 300); // 5 * 1.0 - 1
    expect(hard, 450); // (5 * 1.4 - 1) * 75 kg = 450
  });

  test('an rpe outside 1 to 10 leaves the MET alone', () {
    expect(effortFactor(0), 1);
    expect(effortFactor(11), 1);
    expect(effortFactor(null), 1);
    expect(effortFactor(5), closeTo(1.0, 1e-9));
  });

  test('no weight on file falls back to 75 kg, and a typo does too', () {
    const sets = [SetEffort(met: 5)];
    const window = Duration(hours: 1);
    expect(estimateKcal(bodyKg: null, window: window, sets: sets), 300);
    expect(estimateKcal(bodyKg: 800, window: window, sets: sets), 300);
    expect(estimateKcal(bodyKg: 90, window: window, sets: sets), 360);
  });

  test('a session window is capped at three hours', () {
    final kcal = estimateKcal(
      bodyKg: 75,
      window: const Duration(hours: 9),
      sets: const [SetEffort(met: 5)],
    );
    expect(kcal, 900);
  });

  test('nothing logged and no time give no number at all', () {
    expect(
      estimateKcal(
          bodyKg: 80, window: const Duration(hours: 1), sets: const []),
      isNull,
    );
    expect(
      estimateKcal(
          bodyKg: 80, window: Duration.zero, sets: const [SetEffort(met: 5)]),
      isNull,
    );
  });

  test('cardio counts at its own MET, not at strength training', () {
    final kcal = estimateKcal(
      bodyKg: 75,
      window: const Duration(minutes: 30),
      sets: [SetEffort(met: metByCategory['cardio']!)],
    );
    // (6 - 1) * 75 * 0.5
    expect(kcal, 188);
  });
}
