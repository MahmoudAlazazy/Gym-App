/// Estimated active calories for a logged session.
///
/// The method is openGym's (`frontend/src/lib/active-energy.js`, commit
/// 1160bc0): MET from the Compendium of Physical Activities times body weight
/// times hours, with the 1 MET the body burns sitting still taken back out, so
/// what is left is the active part. Two things are theirs and kept exactly: the
/// effort factor that nudges the MET from how hard the set felt
/// (0.6 + 0.08 * rpe, so 5 is as listed, 10 is about 40% more), and the 75 kg
/// stand-in when no weight is on file.
///
/// What is ours: openGym knows a session's start and end, and its cardio sets
/// carry their own minutes. We have neither, so the session window is what the
/// logs themselves span and each completed set gets an equal share of it.
library;

/// MET by the catalogue's own category, rounded as openGym rounds its table.
/// A category that is not here counts as strength training, which is what most
/// of the catalogue is and what openGym falls back to for a lifted session.
const Map<String, double> metByCategory = <String, double>{
  'strength': 5,
  'olympic': 6,
  'plyometrics': 8,
  'cardio': 6,
  'stretching': 2.3,
};

/// No weight on file: a grown-up of average weight, so the number is sane.
const double fallbackBodyKg = 75;

/// Body weights outside this are typos, not people.
const double minBodyKg = 20;
const double maxBodyKg = 400;

/// A session left running overnight burns no more than a long one.
const Duration maxSessionWindow = Duration(hours: 3);

/// One completed set: the MET of what was done, and how hard it felt.
class SetEffort {
  const SetEffort({required this.met, this.rpe});

  final double met;

  /// 1 to 10, or null when the set was not rated.
  final int? rpe;
}

/// The body weight a session is worked out with, or [fallbackBodyKg].
double bodyKgFor(double? weightKg) {
  final weight = weightKg;
  if (weight == null || weight < minBodyKg || weight > maxBodyKg)
    return fallbackBodyKg;
  return weight;
}

/// How hard it felt nudges the MET: 5 is as listed, 10 about 40% more, 1 about
/// a third less. Anything outside 1 to 10 leaves the MET alone.
double effortFactor(int? rpe) {
  final rating = rpe;
  if (rating == null || rating < 1 || rating > 10) return 1;
  return 0.6 + 0.08 * rating;
}

/// The estimate, rounded, or null when there is nothing to work it out from.
int? estimateKcal({
  required double? bodyKg,
  required Duration window,
  required List<SetEffort> sets,
}) {
  if (sets.isEmpty) return null;
  final hours = _hoursOf(window);
  if (hours <= 0) return null;
  final kg = bodyKgFor(bodyKg);
  final perSet = hours / sets.length;

  var kcal = 0.0;
  for (final set in sets) {
    final met = set.met * effortFactor(set.rpe);
    kcal += (met - 1) * kg * perSet;
  }
  final rounded = kcal.round();
  return rounded < 0 ? 0 : rounded;
}

double _hoursOf(Duration window) {
  if (window.isNegative) return 0;
  final capped = window > maxSessionWindow ? maxSessionWindow : window;
  return capped.inMilliseconds / Duration.millisecondsPerHour;
}
