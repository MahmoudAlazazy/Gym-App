import 'package:flutter/foundation.dart';

import '../domain/entities/food_hit.dart';
import '../domain/entities/meal_entry.dart';
import '../domain/food_shelf.dart';

/// The food picker: what is on the list, which shelf is picked, whether a read
/// is running, and what went wrong.
///
/// The catalogue is seven thousand rows and the API hands out a hundred at a
/// time, so the picker holds a pool: its own first page plus one page per shelf.
/// Picking a shelf narrows that pool on the phone - it never asks the server -
/// and "all" gives the pool back. Typing is the only thing that asks again.
class FoodSearchController extends ChangeNotifier {
  FoodSearchController({
    required this.search,
    required this.initialSlot,
  }) {
    slot = initialSlot;
  }

  /// Null with no backend: the page then says so instead of pretending.
  final Future<List<FoodHit>> Function(String query)? search;

  final MealSlot initialSlot;

  late MealSlot slot;

  /// The rows the list draws: the pool, or the answer to what he typed,
  /// narrowed to the shelf he picked.
  List<FoodHit> hits = const [];

  /// Everything the picker holds, so a shelf costs no request.
  List<FoodHit> pool = const [];

  /// The shelf he picked; null is "all".
  FoodShelf? shelf;

  bool busy = false;
  bool loadingPool = false;
  bool searched = false;
  String? problem;

  /// The rows the last question brought back, before the shelf narrows them.
  List<FoodHit> _source = const [];

  bool _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  void _change(void Function() change) {
    change();
    if (!_disposed) notifyListeners();
  }

  List<FoodHit> _filtered(List<FoodHit> rows) => shelf == null
      ? rows
      : rows
          .where((row) =>
              FoodShelf.of(row.name, nameAr: row.nameAr) == shelf)
          .toList(growable: false);

  /// Fills the pool: the catalogue's first page and one page for each shelf,
  /// in one go. A page that fails is left out instead of failing the picker.
  Future<void> loadPool(String failedMessage) async {
    final read = search;
    if (read == null) return;
    _change(() {
      loadingPool = true;
      problem = null;
    });
    final answers = await Future.wait<List<FoodHit>>([
      for (final query in ['', ...FoodShelf.values.map((s) => s.seed)])
        read(query).catchError((Object _) => const <FoodHit>[]),
    ]);
    if (_disposed) return;
    final seen = <String>{};
    final loaded = <FoodHit>[
      for (final rows in answers)
        for (final row in rows)
          if (seen.add(row.id)) row,
    ]..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    _change(() {
      pool = loaded;
      _source = loaded;
      loadingPool = false;
      searched = true;
      hits = _filtered(loaded);
      problem = loaded.isEmpty ? failedMessage : null;
    });
  }

  /// A shelf, or "all". Pure filtering: no request, no spinner.
  void selectShelf(FoodShelf? next) => _change(() {
        shelf = next;
        hits = _filtered(_source);
      });

  /// A query too short to search: back to the pool, on the shelf he is on.
  void clearHits() => _change(() {
        _source = pool;
        hits = _filtered(pool);
        searched = true;
        problem = null;
      });

  /// Asks the catalogue. [failedMessage] is the sentence for a failed read, in
  /// the page's language, so this stays out of the language table.
  Future<void> run(String value, String failedMessage) async {
    final read = search;
    if (read == null) return;
    _change(() {
      busy = true;
      problem = null;
    });
    try {
      final found = await read(value);
      if (_disposed) return;
      _change(() {
        _source = found;
        hits = _filtered(found);
        busy = false;
        searched = true;
      });
    } catch (_) {
      if (_disposed) return;
      _change(() {
        busy = false;
        searched = true;
        problem = failedMessage;
      });
    }
  }

  void chooseSlot(MealSlot next) => _change(() => slot = next);

  void setProblem(String? message) => _change(() => problem = message);
}
