import 'dart:async';
import 'package:flutter/material.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';
import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../../catalogue/domain/entities/catalogue_exercise.dart';
import '../../../catalogue/presentation/exercise_terms.dart';
import '../../domain/usecases/search_exercises.dart';
import '../exercise_picker_controller.dart';
import '../widgets/exercise_title.dart';

/// Coach-side exercise picker over the catalogue: search, filter by body part
/// and equipment, pick as many as the workout needs.
/// The catalogue is read-only here; coaches never write catalogue rows.
class ExercisePickerScreen extends StatefulWidget {
  const ExercisePickerScreen({
    super.key,
    this.exercises = const [],
    this.initiallySelected = const {},
    this.onDone,
    this.search,
  });

  /// Rows to show before any query, and the fallback when [search] is null
  /// (goldens and demo mode use this).
  final List<CatalogueExercise> exercises;

  /// Live catalogue search. Null means demo mode: the list above is the data.
  final SearchExercises? search;
  final Set<String> initiallySelected;
  final void Function(Set<String> selectedIds)? onDone;

  @override
  State<ExercisePickerScreen> createState() => _ExercisePickerScreenState();
}

class _ExercisePickerScreenState extends State<ExercisePickerScreen> {
  late final ExercisePickerController _ctl = ExercisePickerController(
    given: widget.exercises,
    search: widget.search,
    initiallySelected: widget.initiallySelected,
  );
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    if (_ctl.live) _ctl.load();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _ctl.dispose();
    super.dispose();
  }

  void _onQueryChanged(String value) {
    _ctl.setQuery(value);
    if (!_ctl.live) return;
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), _ctl.load);
  }

  List<String> get _bodyParts {
    final set = _ctl.items.map((e) => e.bodyPart).toSet().toList()..sort();
    return set;
  }

  List<String> get _equipmentOptions {
    final set = _ctl.items.map((e) => e.equipment).toSet().toList()..sort();
    return set;
  }

  List<CatalogueExercise> get _visible {
    if (_ctl.live) return _ctl.items; // the query already went to the database
    final q = _ctl.query.trim().toLowerCase();
    return _ctl.items.where((e) {
      if (_ctl.bodyPart != null && e.bodyPart != _ctl.bodyPart) return false;
      if (_ctl.equipment != null && e.equipment != _ctl.equipment) return false;
      if (q.isEmpty) return true;
      return e.name.toLowerCase().contains(q) ||
          (e.nameAr?.toLowerCase().contains(q) ?? false) ||
          (e.targetMuscle?.toLowerCase().contains(q) ?? false);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _ctl,
      builder: (context, _) => _page(context),
    );
  }

  Widget _page(BuildContext context) {
    final visible = _visible;
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => Navigator.of(context).maybePop(),
                    child: const Icon(Icons.arrow_back,
                        size: 22, color: Colors.white),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(AppLocalizations.of(context).pickExercises,
                        style: AppTypography.title.copyWith(fontSize: 19)),
                  ),
                  Text(
                      AppLocalizations.of(context)
                          .pickedCount(_ctl.selected.length),
                      style: AppTypography.subtitle.copyWith(fontSize: 12.5)),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
              child: Container(
                height: 46,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  color: AppColors.surfaceDeep,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.hairline),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.search,
                        size: 18, color: AppColors.textSecondary),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        onChanged: _onQueryChanged,
                        style: AppTypography.label.copyWith(fontSize: 13.5),
                        decoration: InputDecoration(
                          isDense: true,
                          border: InputBorder.none,
                          hintText:
                              AppLocalizations.of(context).searchCatalogue,
                          hintStyle:
                              AppTypography.subtitle.copyWith(fontSize: 13),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(
              height: 46,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                children: [
                  _filterChip(
                    label: _ctl.bodyPart ??
                        AppLocalizations.of(context).pickerBodyPart,
                    active: _ctl.bodyPart != null,
                    onTap: () => _pickFilter(
                        _bodyParts, _ctl.bodyPart, (v) => _ctl.bodyPart = v),
                  ),
                  const SizedBox(width: 8),
                  _filterChip(
                    label: _ctl.equipment ??
                        AppLocalizations.of(context).pickerEquipment,
                    active: _ctl.equipment != null,
                    onTap: () => _pickFilter(_equipmentOptions, _ctl.equipment,
                        (v) => _ctl.equipment = v),
                  ),
                  if (_ctl.bodyPart != null || _ctl.equipment != null) ...[
                    const SizedBox(width: 8),
                    _filterChip(
                      label: AppLocalizations.of(context).exercisesClear,
                      active: false,
                      onTap: () {
                        _ctl.clearFilters();
                        if (_ctl.live) _ctl.load();
                      },
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 6),
            if (_ctl.live && _ctl.loading)
              const Padding(
                padding: EdgeInsets.only(top: 6),
                child: LinearProgressIndicator(
                    minHeight: 2,
                    backgroundColor: AppColors.surfaceDeep,
                    color: AppColors.red),
              ),
            Expanded(
              child: _ctl.error != null
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(AppLocalizations.of(context).catalogueError,
                            textAlign: TextAlign.center,
                            style:
                                AppTypography.subtitle.copyWith(fontSize: 13)),
                      ),
                    )
                  : visible.isEmpty
                      ? Center(
                          child: Text(
                              AppLocalizations.of(context).nothingMatches,
                              style: AppTypography.subtitle
                                  .copyWith(fontSize: 13)),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                          itemCount: visible.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 8),
                          itemBuilder: (context, i) {
                            final e = visible[i];
                            final picked = _ctl.selected.contains(e.id);
                            return GestureDetector(
                              onTap: () => _ctl.toggle(e.id),
                              child: Container(
                                padding:
                                    const EdgeInsets.fromLTRB(12, 10, 12, 10),
                                decoration: BoxDecoration(
                                  color: picked
                                      ? AppColors.wine
                                      : AppColors.surface,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                      color: picked
                                          ? AppColors.red
                                          : AppColors.hairline,
                                      width: picked ? 1.4 : 1),
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          ScriptText(
                                              // An Arabic page names the
                                              // exercise in Arabic: the
                                              // catalogue carries both.
                                              displayExerciseName(
                                                  Localizations.localeOf(
                                                                  context)
                                                              .languageCode ==
                                                          'ar'
                                                      ? (e.nameAr
                                                                  ?.trim()
                                                                  .isNotEmpty ==
                                                              true
                                                          ? e.nameAr!
                                                          : e.name)
                                                      : e.name),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: AppTypography.label
                                                  .copyWith(fontSize: 13.5)),
                                          const SizedBox(height: 3),
                                          Text(
                                              '${bodyPartName(AppLocalizations.of(context), e.bodyPart)}'
                                              ' · '
                                              '${equipmentName(AppLocalizations.of(context), e.equipment)}',
                                              style: AppTypography.subtitle
                                                  .copyWith(fontSize: 11.5)),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Container(
                                      width: 24,
                                      height: 24,
                                      decoration: BoxDecoration(
                                        color: picked
                                            ? AppColors.red
                                            : Colors.transparent,
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                            color: picked
                                                ? AppColors.red
                                                : AppColors.border,
                                            width: 1.5),
                                      ),
                                      child: picked
                                          ? const Icon(Icons.check,
                                              size: 14, color: Colors.white)
                                          : null,
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: SizedBox(
                height: 46,
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _ctl.selected.isEmpty
                      ? null
                      : () => widget.onDone?.call(_ctl.selected),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.red,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  child: Text(
                      AppLocalizations.of(context)
                          .addToWorkout(_ctl.selected.length),
                      style: AppTypography.label.copyWith(
                          fontSize: 14.5, fontWeight: FontWeight.w700)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _pickFilter(
      List<String> options, String? current, void Function(String?) assign) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.sheet,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.symmetric(vertical: 8),
          children: [
            ListTile(
              title: Text(AppLocalizations.of(context).exercisesAny,
                  style: AppTypography.label.copyWith(fontSize: 14)),
              onTap: () {
                assign(null);
                Navigator.of(context).pop();
              },
            ),
            for (final o in options)
              ListTile(
                title: Text(o,
                    style: AppTypography.label.copyWith(
                        fontSize: 14,
                        color: o == current ? AppColors.red : Colors.white)),
                onTap: () {
                  assign(o);
                  Navigator.of(context).pop();
                },
              ),
          ],
        ),
      ),
    );
  }

  Widget _filterChip(
      {required String label,
      required bool active,
      required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 34,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: active ? AppColors.wine : AppColors.surface,
          borderRadius: BorderRadius.circular(17),
          border: Border.all(
              color: active ? AppColors.red : AppColors.hairlineStrong),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(label,
                style: AppTypography.label.copyWith(
                    fontSize: 12.5,
                    color: active ? AppColors.red : Colors.white)),
            const SizedBox(width: 4),
            Icon(Icons.keyboard_arrow_down,
                size: 16,
                color: active ? AppColors.red : AppColors.textSecondary),
          ],
        ),
      ),
    );
  }
}
