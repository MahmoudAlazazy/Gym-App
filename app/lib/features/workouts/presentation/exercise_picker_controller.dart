import 'package:flutter/foundation.dart';

import '../../catalogue/domain/entities/catalogue_exercise.dart';
import '../domain/entities/exercise.dart';
import '../domain/usecases/search_exercises.dart';

/// The exercise picker: the rows, what is ticked, the query and the two
/// filters, and whether a search is running or failed.
///
/// It was seven setState calls on the screen. The screen listens now and keeps
/// the debounce and the sheets, which need a context.
class ExercisePickerController extends ChangeNotifier {
  ExercisePickerController({
    required this.given,
    required this.search,
    required Set<String> initiallySelected,
  }) {
    items = [...given];
    selected = {...initiallySelected};
  }

  /// The rows the screen was handed, for a build with no API.
  final List<CatalogueExercise> given;

  /// Null without an API, and then the list is filtered here.
  final SearchExercises? search;

  late List<CatalogueExercise> items;
  late Set<String> selected;
  String query = '';
  String? bodyPart;
  String? equipment;
  bool loading = false;
  String? error;

  bool get live => search != null;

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

  static CatalogueExercise toRow(Exercise e) => CatalogueExercise(
        id: e.id,
        name: e.name,
        bodyPart: e.bodyPart,
        equipment: e.equipment,
        targetMuscle: e.targetMuscle,
      );

  Future<void> load() async {
    final read = search;
    if (read == null) return;
    _change(() {
      loading = true;
      error = null;
    });
    final result = await read(
      query: query.isEmpty ? null : query,
      bodyPart: bodyPart,
      equipment: equipment,
    );
    if (_disposed) return;
    _change(() {
      loading = false;
      result.fold(
        (rows) => items = rows.map(toRow).toList(),
        (failure) => error = failure.message,
      );
    });
  }

  /// The query is recorded here; the screen debounces the search itself.
  void setQuery(String value) => _change(() => query = value);

  void toggle(String id) => _change(() {
        selected.contains(id) ? selected.remove(id) : selected.add(id);
      });

  void chooseBodyPart(String? value) => _change(() => bodyPart = value);

  void chooseEquipment(String? value) => _change(() => equipment = value);

  void clearFilters() => _change(() {
        bodyPart = null;
        equipment = null;
      });
}
