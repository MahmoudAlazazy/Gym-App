import 'package:flutter/material.dart';

import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../../../core/ui/widgets/pull_to_refresh.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../domain/entities/catalogue_exercise.dart';
import '../../domain/usecases/browse_catalogue.dart';
import '../../domain/usecases/load_catalogue_filters.dart';
import '../exercise_terms.dart';
import '../../domain/favourites_source.dart';
import '../all_exercises_controller.dart';
import '../widgets/exercise_filter_sheets.dart';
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
    this.filterValues,
    this.initiallySelected = const <String>{},
    this.onDone,
    this.count,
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

  /// The filter values the catalogue offers. Null without an API, and then the
  /// sheets read the rows the screen was handed.
  final LoadCatalogueFilters? filterValues;

  /// Picking mode: the ids already ticked, and where they go when he taps Done.
  /// With no [onDone] this is the library, and a tap opens the exercise.
  final Set<String> initiallySelected;
  final void Function(Set<String> selected)? onDone;

  /// How many rows a filter would return, for the sheets' red button. Null
  /// without an API, and then the sheet counts the rows it was handed.
  final Future<int> Function({String? bodyPart, String? equipment})? count;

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
    filters: widget.filterValues,
    initiallyPicked: widget.initiallySelected,
  );

  @override
  void initState() {
    super.initState();
    _search.addListener(_ctl.load);
    _scroll.addListener(_onScroll);
    _ctl.load();
    _ctl.loadSaved();
    _ctl.loadOptions();
  }

  /// Near the end of the list, ask for the next page. The controller ignores the
  /// call when a page is already on its way or the catalogue is exhausted.
  void _onScroll() {
    if (!_scroll.hasClients) return;
    final position = _scroll.position;
    if (position.pixels >= position.maxScrollExtent - 400) _ctl.loadMore();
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
            // The library's own mark, or - while exercises are being picked for
            // a workout - the way out of the sheet, in the same red the picker
            // used for its Done.
            if (widget.onDone != null)
              GestureDetector(
                onTap: () => widget.onDone!(_ctl.picked),
                behavior: HitTestBehavior.opaque,
                child: Text(l.doneWord,
                    style: AppTypography.caption.copyWith(
                        fontSize: 13,
                        color: AppColors.red,
                        fontWeight: FontWeight.w700)),
              )
            else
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

  Widget _chips(AppLocalizations l) => ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: [
          _chip(
            label: l.filterAll,
            selected: _ctl.chip == 0 && _ctl.equipment == null,
            onTap: _ctl.clearFilters,
          ),
          const SizedBox(width: 8),
          _chip(
            label: l.filterFavourites,
            selected: _ctl.chip == 1,
            star: true,
            onTap: () => _ctl.pick(1),
          ),
          const SizedBox(width: 8),
          // The third filter: what the exercise needs. It narrows the same list
          // the search and the muscle chips narrow, so the three hold together.
          // The muscle groups open his sheet, grouped and illustrated, with
          // the count on its button; the chip row that used to list them one
          // by one is gone.
          _chip(
            label: _ctl.bodyPart == null
                ? 'المجموعة العضلية'
                : bodyPartName(l, _ctl.bodyPart!),
            selected: _ctl.bodyPart != null,
            onTap: () => _pickMuscle(l),
          ),
          const SizedBox(width: 8),
          _chip(
            label: _ctl.equipment == null
                ? l.exercisesEquipment
                : equipmentName(l, _ctl.equipment!),
            selected: _ctl.equipment != null,
            onTap: () => _pickEquipment(l),
          ),
        ],
      );

  Widget _chip(
          {required String label,
          required bool selected,
          bool star = false,
          required VoidCallback onTap}) =>
      GestureDetector(
        onTap: onTap,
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
              if (star) ...[
                Icon(Icons.star_rounded,
                    size: 14,
                    color: selected ? Colors.white : AppColors.textSecondary),
                const SizedBox(width: 5),
              ],
              ScriptText(label,
                  style: AppTypography.label.copyWith(
                    fontSize: 12.5,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: selected ? Colors.white : AppColors.textSecondary,
                  ),
                  maxLines: 1),
            ],
          ),
        ),
      );

  /// The equipment sheet: every value the catalogue counts, plus "all" to drop
  /// the filter. The values are codes ('barbell'), shown in the reader's words.
  /// The count the sheets' red button carries: the catalogue's own answer for
  /// the pending filter, or the rows this screen already holds when there is no
  /// API to ask.
  Future<int> _countFor({String? bodyPart, String? equipment}) async {
    final ask = widget.count;
    if (ask != null) {
      try {
        return await ask(bodyPart: bodyPart, equipment: equipment);
      } catch (_) {
        // A count that cannot be read is not a reason to keep the sheet shut.
      }
    }
    return _ctl.rows.length;
  }

  Future<void> _pickMuscle(AppLocalizations l) async {
    final choice = await showMuscleSheet(
      context,
      current: _ctl.bodyPart,
      countFor: (code) => _countFor(bodyPart: code, equipment: _ctl.equipment),
    );
    if (choice == null) return;
    _ctl.bodyPart = choice.cleared ? null : choice.code;
    await _ctl.load();
  }

  Future<void> _pickEquipment(AppLocalizations l) async {
    final options = _ctl.equipmentOptions;
    final chosen = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.sheet,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(18))),
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.symmetric(vertical: 8),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 6),
              child: ScriptText(l.exercisesEquipment,
                  style: AppTypography.label
                      .copyWith(fontSize: 13, color: AppColors.textSecondary)),
            ),
            ListTile(
              title: ScriptText(l.exercisesAny,
                  style: AppTypography.bodyText
                      .copyWith(color: AppColors.textSecondary)),
              trailing: _ctl.equipment == null
                  ? const Icon(Icons.check, size: 18, color: AppColors.red)
                  : null,
              onTap: () => Navigator.pop(context, ''),
            ),
            for (final code in options)
              ListTile(
                title: ScriptText(equipmentName(l, code),
                    style: AppTypography.bodyText),
                trailing: code == _ctl.equipment
                    ? const Icon(Icons.check, size: 18, color: AppColors.red)
                    : null,
                onTap: () => Navigator.pop(context, code),
              ),
          ],
        ),
      ),
    );
    if (chosen == null) return; // dismissed: leave the filter as it was
    _ctl.chooseEquipment(chosen.isEmpty ? null : chosen);
  }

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
            picked: _ctl.picked.contains(_ctl.rows[i].id),
            onToggleSaved: widget.onDone != null || widget.favourites == null
                ? null
                : () => _ctl.toggleSaved(_ctl.rows[i].id),
            onTap: widget.onDone != null
                ? () => _ctl.togglePicked(_ctl.rows[i].id)
                : widget.onOpen == null
                    ? null
                    : () => widget.onOpen!(_ctl.rows[i]),
          ),
        ));
  }
}
