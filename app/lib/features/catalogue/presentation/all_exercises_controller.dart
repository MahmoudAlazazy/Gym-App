import 'package:flutter/material.dart';

import '../domain/entities/catalogue_exercise.dart';
import '../domain/favourites_source.dart';
import '../domain/usecases/browse_catalogue.dart';
import '../domain/usecases/load_catalogue_filters.dart';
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
    this.filters,
    Set<String> initiallyPicked = const <String>{},
  }) : picked = {...initiallyPicked};

  /// The rows the screen was handed, for a build with no API.
  final List<CatalogueExercise> given;

  /// Null without an API, and then the list is filtered here.
  final BrowseCatalogue? browse;

  /// Null without an API, and then no heart is ever filled.
  final FavouritesSource? favourites;

  final int pageSize;
  final TextEditingController search;

  /// The filter values the catalogue offers. Null without an API, and then the
  /// options come from the rows the screen was handed.
  final LoadCatalogueFilters? filters;

  List<CatalogueExercise> rows = const [];

  /// 0 all, 1 favourites, then the muscle filters.
  int chip = 0;

  /// The equipment code the list is narrowed to, if any. It is its own filter,
  /// not a chip index: the muscle chips are a fixed list the page draws, and
  /// this one's values come from the catalogue.
  String? equipment;

  /// The body part chosen in the muscle sheet, as the catalogue stores it.
  String? bodyPart;

  /// The target muscle chosen in the muscle sheet. Most of his tiles are a
  /// muscle, not a body part, so this is the filter they set; كارديو and
  /// الجسم كامل are the two that set [bodyPart] instead.
  String? target;

  /// What the equipment sheet offers: the codes the catalogue counts, or the
  /// ones read off the rows handed in.
  List<String> bodyPartOptions = const [];
  List<String> equipmentOptions = const [];
  List<String> targetOptions = const [];

  bool loading = false;
  bool failed = false;

  /// Which page of the catalogue is on screen, and whether there is another one
  /// behind it. A page that comes back short is the last one: the catalogue
  /// says nothing else about where it ends.
  int _page = 1;
  bool more = true;
  bool loadingMore = false;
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

  /// The ids ticked in a picking flow (the workout's add-exercises sheet).
  /// Nothing is written here: the caller gets them back when he taps Done.
  Set<String> picked;

  void togglePicked(String id) {
    _change(() {
      picked = picked.contains(id) ? ({...picked}..remove(id)) : {...picked, id};
    });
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
      if (bodyPart != null && e.bodyPart != bodyPart) return false;
      if (target != null && e.targetMuscle != target) return false;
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
    final filter = bodyPart == null ? muscle : MuscleFilter([bodyPart!]);
    _page = 1;
    more = true;
    _change(() {
      loading = true;
      failed = false;
    });
    try {
      // Favourites is a filter over the catalogue he can see: the saved ids come
      // from the server and the rows are the same rows.
      if (chip == 1) {
        final lists = await Future.wait([
          read(
              query: query,
              equipment: equipment,
              target: target,
              limit: pageSize),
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
      // One request per filter value, each carrying the search text and the
      // chosen equipment, so the three filters narrow one list instead of
      // replacing each other.
      final lists = await Future.wait([
        if (filter == null)
          read(
              query: query,
              equipment: equipment,
              target: target,
              limit: pageSize)
        else
          for (final code in filter.codes)
            read(
                query: query,
                bodyPart: code,
                equipment: equipment,
                target: target,
                limit: pageSize),
      ]);
      if (_disposed) return;
      _change(() {
        rows = [for (final list in lists) ...list];
        loading = false;
        more = lists.any((list) => list.length >= pageSize);
      });
    } catch (_) {
      if (_disposed) return;
      _change(() {
        loading = false;
        failed = true;
      });
    }
  }

  /// The next page, appended. The whole catalogue is reachable this way: the
  /// library scrolls until a page comes back short.
  Future<void> loadMore() async {
    final read = browse;
    if (read == null || !more || loadingMore || loading) return;
    final query = search.text.trim();
    final filter = bodyPart == null ? muscle : MuscleFilter([bodyPart!]);
    if (chip == 1) return; // the saved list is one page on purpose
    _change(() {
      loadingMore = true;
    });
    try {
      final next = _page + 1;
      final lists = await Future.wait([
        if (filter == null)
          read(
              query: query,
              equipment: equipment,
              target: target,
              limit: pageSize,
              page: next)
        else
          for (final code in filter.codes)
            read(
                query: query,
                bodyPart: code,
                equipment: equipment,
                target: target,
                limit: pageSize,
                page: next),
      ]);
      if (_disposed) return;
      final added = [for (final list in lists) ...list];
      _change(() {
        rows = [...rows, ...added];
        _page = next;
        more = lists.any((list) => list.length >= pageSize);
        loadingMore = false;
      });
    } catch (_) {
      if (_disposed) return;
      _change(() {
        loadingMore = false;
      });
    }
  }

  /// The values the equipment sheet offers. The catalogue counts them over the
  /// visible rows; without an API they are read off the rows handed in.
  Future<void> loadOptions() async {
    final source = filters;
    if (source != null) {
      try {
        final loaded = await source();
        if (_disposed) return;
        if (!loaded.isEmpty) {
          _change(() {
            bodyPartOptions = loaded.bodyParts;
            equipmentOptions = loaded.equipment;
            targetOptions = loaded.targetMuscles;
          });
          return;
        }
      } catch (_) {
        // No catalogue to ask: fall back to the rows this screen was handed.
      }
    }
    _change(() {
      bodyPartOptions = _codes((e) => e.bodyPart);
      equipmentOptions = _codes((e) => e.equipment);
    });
  }

  List<String> _codes(String Function(CatalogueExercise) of) {
    final set = <String>{
      for (final e in given)
        if (of(e).isNotEmpty) of(e),
    };
    return set.toList()..sort();
  }

  /// The equipment sheet's answer. It narrows the same list the muscle chip and
  /// the search narrow, so all three hold at once.
  void chooseEquipment(String? value) {
    if (equipment == value) return;
    _change(() => equipment = value);
    load();
  }

  /// Back to the whole catalogue: no muscle chip, no equipment.
  void clearFilters() {
    if (chip == 0 && equipment == null && bodyPart == null && target == null) {
      return;
    }
    _change(() {
      chip = 0;
      equipment = null;
      bodyPart = null;
      target = null;
    });
    load();
  }

  /// The muscle sheet's answer. One tile at a time: a body part for the two
  /// tiles the catalogue stores that way, a target muscle for the rest.
  void chooseMuscle({String? bodyPart, String? target}) {
    _change(() {
      this.bodyPart = bodyPart;
      this.target = target;
      chip = 0;
    });
    load();
  }

  bool get hasFilter =>
      chip > 0 || equipment != null || bodyPart != null || target != null;

  void pick(int next) {
    if (chip == next) return;
    _change(() => chip = next);
    load();
  }
}
