import 'package:flutter/material.dart';

import '../domain/entities/catalogue_exercise.dart';
import '../domain/usecases/browse_catalogue.dart';

/// The catalogue as the client sees it: the rows on screen, the two filters,
/// and whether a read is running or failed.
///
/// It was seven setState calls on the screen. The screen listens now.
class CatalogueBrowseController extends ChangeNotifier {
  CatalogueBrowseController({
    required this.given,
    required this.browse,
    required this.search,
  }) {
    // What the screen was handed, shown before the first read answers, exactly
    // as the page drew it before it had a controller.
    rows = given;
  }

  /// The rows the screen was handed. With no [browse] the list is filtered from
  /// these, so goldens and demo mode render the same widget tree.
  final List<CatalogueExercise> given;

  /// Null without an API, and then the filtering happens here on [given].
  final BrowseCatalogue? browse;

  final TextEditingController search;

  late List<CatalogueExercise> rows;
  String? bodyPart;
  String? equipment;
  bool loading = false;
  String? error;

  bool get live => browse != null;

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

  /// Filters what it was given, or asks the server for the current query.
  Future<void> load() async {
    if (!live) {
      final q = search.text.trim().toLowerCase();
      _change(() {
        rows = given.where((e) {
          final matchesText = q.isEmpty || e.name.toLowerCase().contains(q);
          final matchesPart = bodyPart == null || e.bodyPart == bodyPart;
          final matchesKit = equipment == null || e.equipment == equipment;
          return matchesText && matchesPart && matchesKit;
        }).toList();
      });
      return;
    }
    _change(() {
      loading = true;
      error = null;
    });
    try {
      final loaded = await browse!(
        query: search.text,
        bodyPart: bodyPart,
        equipment: equipment,
      );
      if (_disposed) return;
      _change(() {
        rows = loaded;
        loading = false;
      });
    } catch (e, stack) {
      // The user sees one sentence; the cause goes to the log so a failure can
      // be diagnosed instead of disappearing into a spinner.
      debugPrint('[catalogue] browse failed: $e');
      debugPrintStack(stackTrace: stack, maxFrames: 6);
      if (_disposed) return;
      _change(() {
        error = 'Could not load the catalogue.'; // replaced at render time
        loading = false;
      });
    }
  }

  /// The filter a sheet came back with. The caller reloads afterwards, so this
  /// only records the choice.
  void chooseBodyPart(String? value) => _change(() => bodyPart = value);

  void chooseEquipment(String? value) => _change(() => equipment = value);

  void clearFilters() => _change(() {
        bodyPart = null;
        equipment = null;
      });
}
