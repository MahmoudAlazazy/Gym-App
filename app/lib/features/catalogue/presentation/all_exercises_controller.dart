import 'package:flutter/material.dart';

import '../domain/entities/catalogue_exercise.dart';
import '../domain/favourites_source.dart';
import '../domain/usecases/browse_catalogue.dart';
import 'screens/all_exercises_screen.dart';

/// The catalogue list with its chips, its search and its hearts.
///
/// It was nine setState calls on the screen. The screen listens now; the rows,
/// the chosen chip, the loading and failed flags and the saved ids all live
/// here, and the rules are the ones the screen used.
class AllExercisesController extends ChangeNotifier {
  AllExercisesController({
    required this.given,
    required this.browse,
    required this.favourites,
    required this.pageSize,
    required this.search,
  });

  /// The rows the screen was handed, for a build with no API.
  final List<CatalogueExercise> given;

  /// Null without an API, and then the list is filtered here.
  final BrowseCatalogue? browse;

  /// Null without an API, and then no heart is ever filled.
  final FavouritesSource? favourites;

  final int pageSize;
  final TextEditingController search;

  List<CatalogueExercise> rows = const [];

  /// 0 all, 1 favourites, then the muscle filters.
  int chip = 0;

  bool loading = false;
  bool failed = false;
  Set<String> saved = const {};

  bool _disposed = false;

  MuscleFilter? get muscle =>
      chip >= 2 ? AllExercisesScreen.filters[chip - 2] : null;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  void _change(void Function() change) {
    change();
    if (!_disposed) notifyListeners();
  }

  /// Reads the ids he has saved. A list that could not be read leaves the
  /// hearts empty rather than claiming an exercise is not saved when it is.
  Future<void> loadSaved() async {
    final source = favourites;
    if (source == null) return;
    try {
      final ids = await source.ids();
      if (_disposed) return;
      _change(() => saved = ids);
    } catch (_) {
      // Nothing to do: the hearts stay as they were.
    }
  }

  /// Saving is one tap and one row: shown at once, put back if the server says
  /// no.
  Future<void> toggleSaved(String id) async {
    final source = favourites;
    if (source == null) return;
    final wasSaved = saved.contains(id);
    _change(() {
      saved = wasSaved ? ({...saved}..remove(id)) : {...saved, id};
    });
    try {
      if (wasSaved) {
        await source.remove(id);
      } else {
        await source.add(id);
      }
    } catch (_) {
      if (_disposed) return;
      _change(() {
        saved = wasSaved ? {...saved, id} : ({...saved}..remove(id));
      });
    }
  }

  /// Filtering the list it was handed: the same rules the server applies.
  void _loadLocal() {
    final query = search.text.trim().toLowerCase();
    final filter = muscle;
    final filtered = given.where((e) {
      if (filter != null && !filter.codes.contains(e.bodyPart)) return false;
      if (query.isEmpty) return true;
      return e.name.toLowerCase().contains(query) ||
          (e.nameAr ?? '').toLowerCase().contains(query);
    }).toList();
    _change(() {
      rows = chip == 1 ? const [] : filtered;
      loading = false;
      failed = false;
    });
  }

  Future<void> load() async {
    final read = browse;
    if (read == null) {
      _loadLocal();
      return;
    }
    final query = search.text.trim();
    final filter = muscle;
    _change(() {
      loading = true;
      failed = false;
    });
    try {
      // Favourites is a filter over the catalogue he can see: the saved ids come
      // from the server and the rows are the same rows.
      if (chip == 1) {
        final lists = await Future.wait([
          read(query: query, limit: pageSize),
        ]);
        if (_disposed) return;
        _change(() {
          rows = [
            for (final list in lists)
              for (final row in list)
                if (saved.contains(row.id)) row,
          ];
          loading = false;
        });
        return;
      }
      final lists = await Future.wait([
        if (filter == null)
          read(query: query, limit: pageSize)
        else
          for (final code in filter.codes)
            read(query: query, bodyPart: code, limit: pageSize),
      ]);
      if (_disposed) return;
      _change(() {
        rows = [for (final list in lists) ...list];
        loading = false;
      });
    } catch (_) {
      if (_disposed) return;
      _change(() {
        loading = false;
        failed = true;
      });
    }
  }

  void pick(int next) {
    if (chip == next) return;
    _change(() => chip = next);
    load();
  }
}
