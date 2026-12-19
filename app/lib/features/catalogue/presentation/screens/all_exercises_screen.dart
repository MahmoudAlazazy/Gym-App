import 'package:flutter/material.dart';

import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../domain/entities/catalogue_exercise.dart';
import '../../domain/usecases/browse_catalogue.dart';
import '../exercise_terms.dart';
import '../../data/datasources/api_favourites_source.dart';
import '../widgets/exercise_card.dart';

/// The muscle chips, in the order the page shows them. Arms and legs are one
/// chip each: that is how he asked for them, not how the catalogue stores them.
class MuscleFilter {
  const MuscleFilter(this.codes);
  final List<String> codes;

  String label(AppLocalizations l) => codes.length == 1
      ? bodyPartName(l, codes.first)
      : '${bodyPartName(l, codes.first)} و${bodyPartName(l, codes.last)}';
}

/// The exercise library: a search, the muscle chips, and the catalogue as rows.
///
/// Every row is the same [ExerciseRow] the catalogue list draws, so the two
/// screens cannot drift apart, and a row opens the exercise page that is
/// already shipped.
class AllExercisesScreen extends StatefulWidget {
  const AllExercisesScreen({
    super.key,
    this.browse,
    this.exercises = const [],
    this.onOpen,
    this.pageSize = 40,
    this.favourites,
  });

  final BrowseCatalogue? browse;

  /// A list handed straight in, for a capture or a test. With no [browse] the
  /// screen filters these itself, so the same widget tree renders either way.
  final List<CatalogueExercise> exercises;
  final void Function(CatalogueExercise exercise)? onOpen;
  final int pageSize;

  /// The saved list, on the server. Null with no backend, which is also what
  /// hides the heart.
  final ApiFavouritesSource? favourites;

  static const List<MuscleFilter> filters = [
    MuscleFilter(['chest']),
    MuscleFilter(['back']),
    MuscleFilter(['upper legs', 'lower legs']),
    MuscleFilter(['shoulders']),
    MuscleFilter(['upper arms', 'lower arms']),
    MuscleFilter(['waist']),
    MuscleFilter(['full body']),
    MuscleFilter(['cardio']),
    MuscleFilter(['neck']),
  ];

  @override
  State<AllExercisesScreen> createState() => _AllExercisesScreenState();
}

class _AllExercisesScreenState extends State<AllExercisesScreen> {
  final _search = TextEditingController();
  final ScrollController _scroll = ScrollController();
  List<CatalogueExercise> _rows = const [];
  int _chip = 0; // 0 all, 1 favourites, then the muscle filters
  bool _loading = false;
  bool _failed = false;
  Set<String> _saved = const {};

  @override
  void initState() {
    super.initState();
    _search.addListener(_reload);
    _load();
    _loadSaved();
  }

  @override
  void dispose() {
    _search.dispose();
    _scroll.dispose();
    super.dispose();
  }

  MuscleFilter? get _muscle =>
      _chip >= 2 ? AllExercisesScreen.filters[_chip - 2] : null;

  Future<void> _reload() => _load();

  Future<void> _loadSaved() async {
    final source = widget.favourites;
    if (source == null) return;
    try {
      final ids = await source.ids();
      if (mounted) setState(() => _saved = ids);
    } catch (_) {
      // A list that could not be read leaves the hearts empty rather than
      // claiming an exercise is not saved when it is.
    }
  }

  /// Saving is one tap and one row: shown at once, put back if the server says no.
  Future<void> _toggleSaved(String id) async {
    final source = widget.favourites;
    if (source == null) return;
    final wasSaved = _saved.contains(id);
    setState(() {
      _saved = wasSaved ? ({..._saved}..remove(id)) : {..._saved, id};
    });
    try {
      if (wasSaved) {
        await source.remove(id);
      } else {
        await source.add(id);
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saved = wasSaved ? {..._saved, id} : ({..._saved}..remove(id));
      });
    }
  }

  /// Filtering the list it was handed: the same rules the server applies.
  void _loadLocal() {
    final query = _search.text.trim().toLowerCase();
    final muscle = _muscle;
    final rows = widget.exercises.where((e) {
      if (muscle != null && !muscle.codes.contains(e.bodyPart)) return false;
      if (query.isEmpty) return true;
      return e.name.toLowerCase().contains(query) ||
          (e.nameAr ?? '').toLowerCase().contains(query);
    }).toList();
    setState(() {
      _rows = _chip == 1 ? const [] : rows;
      _loading = false;
      _failed = false;
    });
  }

  Future<void> _load() async {
    final browse = widget.browse;
    if (browse == null) {
      _loadLocal();
      return;
    }
    final query = _search.text.trim();
    final muscle = _muscle;
    setState(() {
      _loading = true;
      _failed = false;
    });
    try {
      // Favourites is a filter over the catalogue he can see: the saved ids come
      // from the server and the rows are the same rows.
      if (_chip == 1) {
        final lists = await Future.wait([
          browse(query: query, limit: widget.pageSize),
        ]);
        if (!mounted) return;
        setState(() {
          _rows = [
            for (final list in lists)
              for (final row in list)
                if (_saved.contains(row.id)) row,
          ];
          _loading = false;
        });
        return;
      }
      final lists = await Future.wait([
        if (muscle == null)
          browse(query: query, limit: widget.pageSize)
        else
          for (final code in muscle.codes)
            browse(query: query, bodyPart: code, limit: widget.pageSize),
      ]);
      if (!mounted) return;
      setState(() {
        _rows = [for (final list in lists) ...list];
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _failed = true;
      });
    }
  }

  void _pick(int chip) {
    if (_chip == chip) return;
    setState(() => _chip = chip);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _header(l),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: _searchField(l),
            ),
            SizedBox(height: 42, child: _chips(l)),
            const SizedBox(height: 6),
            Expanded(child: _list(l)),
          ],
        ),
      ),
    );
  }

  Widget _header(AppLocalizations l) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
        child: Row(
          children: [
            Expanded(
              child: ScriptText(l.exerciseLibrary,
                  style: AppTypography.title
                      .copyWith(fontSize: 24, letterSpacing: -0.5),
                  maxLines: 1),
            ),
            // The library's own mark: the app's red, one rounded tile, the same
            // weight as the header text.
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: const Color(0x29FF3B3B),
                borderRadius: BorderRadius.circular(11),
              ),
              child: const Icon(Icons.fitness_center_rounded,
                  size: 19, color: AppColors.red),
            ),
          ],
        ),
      );

  Widget _searchField(AppLocalizations l) => Container(
        height: 44,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.hairline),
        ),
        child: Row(
          children: [
            const Icon(Icons.search_rounded,
                size: 19, color: AppColors.textDim),
            const SizedBox(width: 8),
            Expanded(
              child: TextField(
                controller: _search,
                textInputAction: TextInputAction.search,
                style: AppTypography.bodyText.copyWith(fontSize: 13.5),
                decoration: InputDecoration(
                  isDense: true,
                  border: InputBorder.none,
                  hintText: l.searchExercisesHint,
                  hintStyle: AppTypography.bodyText
                      .copyWith(fontSize: 13.5, color: AppColors.textDim),
                ),
              ),
            ),
            if (_search.text.isNotEmpty)
              GestureDetector(
                onTap: () {
                  _search.clear();
                  _load();
                },
                child: const Icon(Icons.close_rounded,
                    size: 17, color: AppColors.textDim),
              ),
          ],
        ),
      );

  Widget _chips(AppLocalizations l) => ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: AllExercisesScreen.filters.length + 2,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, i) {
          final selected = i == _chip;
          final label = i == 0
              ? l.filterAll
              : i == 1
                  ? l.filterFavourites
                  : AllExercisesScreen.filters[i - 2].label(l);
          return GestureDetector(
            onTap: () => _pick(i),
            behavior: HitTestBehavior.opaque,
            child: Container(
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(horizontal: 15),
              decoration: BoxDecoration(
                color: selected ? AppColors.red : AppColors.surface,
                borderRadius: BorderRadius.circular(11),
                border: Border.all(
                    color: selected ? AppColors.red : AppColors.hairline),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (i == 1) ...[
                    Icon(Icons.star_rounded,
                        size: 14,
                        color:
                            selected ? Colors.white : AppColors.textSecondary),
                    const SizedBox(width: 5),
                  ],
                  ScriptText(label,
                      style: AppTypography.label.copyWith(
                        fontSize: 12.5,
                        fontWeight:
                            selected ? FontWeight.w700 : FontWeight.w500,
                        color:
                            selected ? Colors.white : AppColors.textSecondary,
                      ),
                      maxLines: 1),
                ],
              ),
            ),
          );
        },
      );

  Widget _list(AppLocalizations l) {
    if (_failed) {
      return Center(
        child: ScriptText(l.loadErrorTitle,
            style: AppTypography.bodyText
                .copyWith(color: AppColors.textSecondary)),
      );
    }
    if (_chip == 1 && _saved.isEmpty) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(24, 40, 24, 24),
        child: ScriptText(l.favouritesEmptyBody,
            style: AppTypography.bodyText
                .copyWith(color: AppColors.textSecondary, height: 1.5),
            maxLines: 4),
      );
    }
    if (_rows.isEmpty && _loading) {
      return const Center(
        child: SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(
                strokeWidth: 2.2, color: AppColors.red)),
      );
    }
    if (_rows.isEmpty) {
      return Center(
        child: ScriptText(l.exercisesEmpty,
            style: AppTypography.bodyText
                .copyWith(color: AppColors.textSecondary)),
      );
    }
    return GridView.builder(
      controller: _scroll,
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 0.64,
      ),
      itemCount: _rows.length,
      itemBuilder: (context, i) => ExerciseCard(
        exercise: _rows[i],
        arabic: Localizations.localeOf(context).languageCode == 'ar',
        saved: _saved.contains(_rows[i].id),
        onToggleSaved:
            widget.favourites == null ? null : () => _toggleSaved(_rows[i].id),
        onTap: widget.onOpen == null ? null : () => widget.onOpen!(_rows[i]),
      ),
    );
  }
}
