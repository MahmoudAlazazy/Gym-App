import 'package:flutter/foundation.dart';

import '../domain/entities/food_hit.dart';
import '../domain/entities/meal_entry.dart';

/// The food search: what came back, whether a request is running, whether he
/// has searched yet, what went wrong, and the slot the entry will go to.
///
/// It was six setState calls on the screen. The screen listens now, and keeps
/// the debounce and the sheet, which need a context.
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

  List<FoodHit> hits = const [];
  bool busy = false;
  bool searched = false;
  String? problem;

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

  /// A query too short to search: nothing is shown and nothing is said.
  void clearHits() => _change(() {
        hits = const [];
        searched = false;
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
        hits = found;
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
