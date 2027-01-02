// The add-exercise picker, as a list.
//
// His layout: a search, two wide buttons that open the muscle and the equipment
// sheets, then one row per exercise - the still on the right, the Arabic name
// in bold with its muscle group under it, and a small round (i) on the left.
// The library tab keeps its grid; this list is the picker only.
import 'package:flutter/material.dart';

import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/remote_photo.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../domain/entities/catalogue_exercise.dart';
import '../../domain/usecases/browse_catalogue.dart';
import '../../domain/usecases/load_catalogue_filters.dart';
import '../all_exercises_controller.dart';
import '../exercise_terms.dart';
import '../widgets/exercise_filter_sheets.dart';

class ExercisePickerScreen extends StatefulWidget {
  const ExercisePickerScreen({
    super.key,
    this.browse,
    this.filterValues,
    this.count,
    this.onDone,
    this.initiallySelected = const <String>{},
    this.onInfo,
  });

  final BrowseCatalogue? browse;
  final LoadCatalogueFilters? filterValues;
  final FilterCount? count;
  final void Function(Set<String> picked)? onDone;
  final Set<String> initiallySelected;

  /// The small (i): what it opens is the host's call.
  final void Function(CatalogueExercise exercise)? onInfo;

  @override
  State<ExercisePickerScreen> createState() => _ExercisePickerScreenState();
}

class _ExercisePickerScreenState extends State<ExercisePickerScreen> {
  final _search = TextEditingController();
  final ScrollController _scroll = ScrollController();
  late final AllExercisesController _ctl = AllExercisesController(
    given: const [],
    browse: widget.browse,
    favourites: null,
    pageSize: 40,
    search: _search,
    filters: widget.filterValues,
    initiallyPicked: widget.initiallySelected,
  );
  final Set<String> _picked = {};

  @override
  void initState() {
    super.initState();
    _picked.addAll(widget.initiallySelected);
    _search.addListener(_ctl.load);
    _scroll.addListener(_onScroll);
    _ctl.load();
    _ctl.loadOptions();
  }

  void _onScroll() {
    if (!_scroll.hasClients) return;
    if (_scroll.position.pixels >= _scroll.position.maxScrollExtent - 300) {
      _ctl.loadMore();
    }
  }

  @override
  void dispose() {
    _search.dispose();
    _scroll.dispose();
    _ctl.dispose();
    super.dispose();
  }

  Future<int> _countFor(
      {String? bodyPart, String? target, String? equipment}) async {
    final ask = widget.count;
    if (ask != null) {
      try {
        return await ask(
            bodyPart: bodyPart, target: target, equipment: equipment);
      } catch (_) {
        // A count that cannot be read is not a reason to keep the sheet shut.
      }
    }
    return _ctl.rows.length;
  }

  Future<void> _pickMuscle(AppLocalizations l) async {
    final choice = await showMuscleSheet(
      context,
      current: _ctl.target ?? _ctl.bodyPart,
      countFor: ({String? bodyPart, String? target, String? equipment}) =>
          _countFor(
              bodyPart: bodyPart, target: target, equipment: _ctl.equipment),
      otherTargets: _ctl.targetOptions,
    );
    if (choice == null) return;
    _ctl.chooseMuscle(
        bodyPart: choice.cleared ? null : choice.bodyPart,
        target: choice.cleared ? null : choice.target);
  }

  Future<void> _pickEquipment(AppLocalizations l) async {
    final choice = await showEquipmentSheet(
      context,
      current: _ctl.equipment,
      countFor: ({String? bodyPart, String? target, String? equipment}) =>
          _countFor(
              bodyPart: _ctl.bodyPart,
              target: _ctl.target,
              equipment: equipment),
      otherEquipment: _ctl.equipmentOptions,
    );
    if (choice == null) return;
    _ctl.chooseEquipment(choice.cleared ? null : choice.equipment);
  }

  void _toggle(CatalogueExercise e) {
    setState(() {
      if (!_picked.remove(e.id)) _picked.add(e.id);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return ListenableBuilder(
      listenable: _ctl,
      builder: (context, _) => Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
            child: _searchField(l),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(
                  child: _wideButton('كل العضلات', () => _pickMuscle(l)),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _wideButton('كل المعدات', () => _pickEquipment(l)),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 8),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: ScriptText('التمارين الشائعة',
                  style: AppTypography.title.copyWith(fontSize: 16),
                  maxLines: 1),
            ),
          ),
          Expanded(child: _rows(l)),
          _doneBar(),
        ],
      ),
    );
  }

  /// The way out with the picks: the host pops with whatever this hands it.
  Widget _doneBar() => Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
        child: GestureDetector(
          key: const ValueKey('picker-done'),
          onTap: _picked.isEmpty || widget.onDone == null
              ? null
              : () => widget.onDone!(_picked),
          behavior: HitTestBehavior.opaque,
          child: Container(
            height: 46,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: _picked.isEmpty ? AppColors.surfaceRaised : AppColors.red,
              borderRadius: BorderRadius.circular(13),
            ),
            child: ScriptText('إضافة (${_picked.length})',
                style: AppTypography.label.copyWith(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: _picked.isEmpty
                        ? AppColors.textSecondary
                        : Colors.white),
                maxLines: 1),
          ),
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
                  hintText: 'ابحث عن تمرين',
                  hintStyle: AppTypography.bodyText
                      .copyWith(fontSize: 13.5, color: AppColors.textDim),
                ),
              ),
            ),
          ],
        ),
      );

  Widget _wideButton(String label, VoidCallback onTap) => GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          height: 42,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.hairline),
          ),
          child: ScriptText(label,
              style: AppTypography.label.copyWith(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary),
              maxLines: 1),
        ),
      );

  Widget _rows(AppLocalizations l) {
    if (_ctl.failed) {
      return Center(
        child: ScriptText(l.loadErrorTitle,
            style: AppTypography.bodyText
                .copyWith(color: AppColors.textSecondary)),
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
    return ListView.separated(
      controller: _scroll,
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
      itemCount: _ctl.rows.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (context, i) {
        final e = _ctl.rows[i];
        return _row(e, l);
      },
    );
  }

  Widget _row(CatalogueExercise e, AppLocalizations l) {
    final picked = _picked.contains(e.id);
    return GestureDetector(
      key: ValueKey('picker-row-${e.id}'),
      onTap: () => _toggle(e),
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
              color: picked ? AppColors.red : AppColors.hairline,
              width: picked ? 1.4 : 1),
        ),
        child: Row(
          children: [
            _still(e),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ScriptText(e.nameAr ?? e.name,
                      style: AppTypography.label.copyWith(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary),
                      maxLines: 2),
                  const SizedBox(height: 3),
                  ScriptText(bodyPartName(l, e.bodyPart),
                      style: AppTypography.caption.copyWith(
                          fontSize: 11, color: AppColors.textSecondary),
                      maxLines: 1),
                ],
              ),
            ),
            const SizedBox(width: 8),
            GestureDetector(
              key: ValueKey('picker-info-${e.id}'),
              onTap: widget.onInfo == null ? null : () => widget.onInfo!(e),
              behavior: HitTestBehavior.opaque,
              child: Container(
                width: 26,
                height: 26,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.hairline),
                ),
                child: const Icon(Icons.info_outline_rounded,
                    size: 15, color: AppColors.textSecondary),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _still(CatalogueExercise e) {
    final url = e.mediaUrl;
    return SizedBox(
      width: 56,
      height: 56,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: ColoredBox(
          color: AppColors.surfaceAlt,
          child: url == null
              ? const Icon(Icons.fitness_center_rounded,
                  size: 20, color: AppColors.textDim)
              : RemotePhoto(url,
                  fit: BoxFit.contain,
                  errorWidget: const Icon(Icons.fitness_center_rounded,
                      size: 20, color: AppColors.textDim)),
        ),
      ),
    );
  }
}
