import 'package:flutter/material.dart';

import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../../../core/ui/widgets/pull_to_refresh.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../domain/entities/catalogue_exercise.dart';
import '../../domain/usecases/browse_catalogue.dart';
import '../exercise_terms.dart';
import '../../domain/favourites_source.dart';
import '../all_exercises_controller.dart';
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
  final FavouritesSource? favourites;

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
  late final AllExercisesController _ctl = AllExercisesController(
    given: widget.exercises,
    browse: widget.browse,
    favourites: widget.favourites,
    pageSize: widget.pageSize,
    search: _search,
  );

  @override
  void initState() {
    super.initState();
    _search.addListener(_ctl.load);
    _ctl.load();
    _ctl.loadSaved();
  }

  @override
  void dispose() {
    _search.dispose();
    _scroll.dispose();
    _ctl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _ctl,
      builder: (context, _) => _page(context),
    );
  }

  Widget _page(BuildContext context) {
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
                  _ctl.load();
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
          final selected = i == _ctl.chip;
          final label = i == 0
              ? l.filterAll
              : i == 1
                  ? l.filterFavourites
                  : AllExercisesScreen.filters[i - 2].label(l);
          return GestureDetector(
            onTap: () => _ctl.pick(i),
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
    if (_ctl.failed) {
      return Center(
        child: ScriptText(l.loadErrorTitle,
            style: AppTypography.bodyText
                .copyWith(color: AppColors.textSecondary)),
      );
    }
    if (_ctl.chip == 1 && _ctl.saved.isEmpty) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(24, 40, 24, 24),
        child: ScriptText(l.favouritesEmptyBody,
            style: AppTypography.bodyText
                .copyWith(color: AppColors.textSecondary, height: 1.5),
            maxLines: 4),
      );
    }
    if (_ctl.rows.isEmpty && _ctl.loading) {
      return const Center(
        child: SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(
                strokeWidth: 2.2, color: AppColors.red)),
      );
    }
    if (_ctl.rows.isEmpty) {
      return Center(
        child: ScriptText(l.exercisesEmpty,
            style: AppTypography.bodyText
                .copyWith(color: AppColors.textSecondary)),
      );
    }
    return PullToRefresh(
      onRefresh: _ctl.load,
      child: GridView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      controller: _scroll,
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 0.64,
      ),
      itemCount: _ctl.rows.length,
      itemBuilder: (context, i) => ExerciseCard(
        exercise: _ctl.rows[i],
        arabic: Localizations.localeOf(context).languageCode == 'ar',
        saved: _ctl.saved.contains(_ctl.rows[i].id),
        onToggleSaved: widget.favourites == null
            ? null
            : () => _ctl.toggleSaved(_ctl.rows[i].id),
        onTap:
            widget.onOpen == null ? null : () => widget.onOpen!(_ctl.rows[i]),
      ),
    ));
  }
}
