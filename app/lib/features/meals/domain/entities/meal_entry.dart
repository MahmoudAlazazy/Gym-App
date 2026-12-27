/// One thing the client ate, with the numbers frozen at the moment he logged it.
///
/// The snapshot is the point: a catalogue food can change its numbers or
/// disappear, and this row must still say what it said the day it was logged.
class MealEntry {
  const MealEntry({
    required this.id,
    required this.eatenOn,
    required this.slot,
    required this.name,
    required this.amount,
    required this.unit,
    required this.energyKcal,
    this.proteinG = 0,
    this.carbG = 0,
    this.fatG = 0,
    this.fibreG,
    this.foodId,
    this.photoId,
    this.brand,
    this.grams,
    this.isEstimate = false,
    this.note,
  });

  final String id;
  final DateTime eatenOn;
  final MealSlot slot;
  final String name;
  final double amount;
  final String unit;
  final double energyKcal;
  final double proteinG;
  final double carbG;
  final double fatG;
  final double? fibreG;

  /// Null for a free-text meal: it has no catalogue record and still carries
  /// its own numbers.
  final String? foodId;
  final String? photoId;
  final String? brand;
  final double? grams;
  final bool isEstimate;
  final String? note;
}

enum MealSlot {
  breakfast('breakfast'),
  lunch('lunch'),
  dinner('dinner'),
  snack('snack');

  const MealSlot(this.wire);
  final String wire;

  static MealSlot fromWire(String value) => MealSlot.values
      .firstWhere((s) => s.wire == value, orElse: () => MealSlot.snack);
}

/// A day's totals, summed from the entries themselves - never from a target.
class DailyTotals {
  const DailyTotals({
    this.energyKcal = 0,
    this.proteinG = 0,
    this.carbG = 0,
    this.fatG = 0,
    this.entryCount = 0,
  });

  final double energyKcal;
  final double proteinG;
  final double carbG;
  final double fatG;
  final int entryCount;

  static DailyTotals of(Iterable<MealEntry> entries) {
    var e = 0.0, p = 0.0, c = 0.0, f = 0.0;
    var n = 0;
    for (final entry in entries) {
      e += entry.energyKcal;
      p += entry.proteinG;
      c += entry.carbG;
      f += entry.fatG;
      n++;
    }
    return DailyTotals(
        energyKcal: e, proteinG: p, carbG: c, fatG: f, entryCount: n);
  }
}
