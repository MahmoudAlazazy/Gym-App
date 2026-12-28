import 'package:flutter/material.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';
import '../../../../core/i18n/locale_scope.dart';
import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../domain/entities/catalogue_exercise.dart';
import '../../domain/usecases/browse_catalogue.dart';
import '../../domain/usecases/load_catalogue_filters.dart';
import '../catalogue_browse_controller.dart';
import '../exercise_terms.dart';
import '../widgets/exercise_row.dart';

/// The catalogue as the client sees it: search, a body-part filter, an
/// equipment filter, and the rows themselves. Read-only for every role.
///
/// With [browse] the list is live. Without it (goldens, demo mode) the screen
/// filters whatever it was given, so the same widget tree renders either way.
class ExerciseBrowseScreen extends StatefulWidget {
  const ExerciseBrowseScreen({
    super.key,
    this.exercises = const [],
    this.browse,
    this.onOpen,
    this.filters,
  });

  final List<CatalogueExercise> exercises;
  final BrowseCatalogue? browse;
  final void Function(CatalogueExercise exercise)? onOpen;

  /// Where the two sheets get their options. Without it they are read off
  /// [exercises], which is what a capture hands in and what the live route used
  /// to leave empty: both sheets opened with nothing but "all" in them.
  final LoadCatalogueFilters? filters;

  @override
  State<ExerciseBrowseScreen> createState() => _ExerciseBrowseScreenState();
}

class _ExerciseBrowseScreenState extends State<ExerciseBrowseScreen> {
  final _search = TextEditingController();
  late final CatalogueBrowseController _ctl = CatalogueBrowseController(
    given: widget.exercises,
    browse: widget.browse,
    search: _search,
  );

  /// What the body-part and equipment sheets offer.
  List<String> _bodyPartOptions = const [];
  List<String> _equipmentOptions = const [];

  @override
  void initState() {
    super.initState();
    _bodyPartOptions = _bodyPartOptionsFromRows;
    _equipmentOptions = _equipmentOptionsFromRows;
    _loadOptions();
    _search.addListener(_ctl.load);
    // Open with the list, not with an empty screen that waits for a keystroke.
    // The read is cache-first, so a second visit paints the previous rows while
    // the fresh copy is on its way.
    if (_ctl.live) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _ctl.load();
      });
    }
  }

  @override
  void dispose() {
    _search.dispose();
    _ctl.dispose();
    super.dispose();
  }

  /// The catalogue's own filter values, when there is one to ask.
  Future<void> _loadOptions() async {
    final source = widget.filters;
    if (source == null) return;
    try {
      final loaded = await source();
      if (!mounted || loaded.isEmpty) return;
      setState(() {
        _bodyPartOptions = loaded.bodyParts;
        _equipmentOptions = loaded.equipment;
      });
    } catch (_) {
      // The sheets keep the values read off the rows rather than opening empty.
    }
  }

  List<String> get _equipmentOptionsFromRows {
    final set = <String>{for (final e in widget.exercises) e.equipment};
    final list = set.toList()..sort();
    return list;
  }

  List<String> get _bodyPartOptionsFromRows {
    final set = <String>{for (final e in widget.exercises) e.bodyPart};
    final list = set.toList()..sort();
    return list;
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _ctl,
      builder: (context, _) => _page(context),
    );
  }

  Widget _page(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
              child: Row(
                children: [
                  Expanded(
                    child: Text(AppLocalizations.of(context).exercisesTitle,
                        style: AppTypography.screenTitleUpright),
                  ),
                  _LanguageSwitch(),
                  const SizedBox(width: 10),
                  Text(
                      AppLocalizations.of(context)
                          .exercisesShown(_ctl.rows.length),
                      style: AppTypography.caption
                          .copyWith(color: AppColors.textDim)),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Container(
                height: 44,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: AppColors.field,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.hairline),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.search,
                        size: 18, color: AppColors.textDim),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _search,
                        style: AppTypography.bodyText.copyWith(fontSize: 14),
                        cursorColor: AppColors.red,
                        decoration: InputDecoration(
                          isDense: true,
                          border: InputBorder.none,
                          hintText:
                              AppLocalizations.of(context).exercisesSearch,
                          hintStyle: const TextStyle(
                              color: AppColors.placeholder, fontSize: 14),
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
                  _chip(
                    label: _ctl.bodyPart == null
                        ? AppLocalizations.of(context).exercisesBodyPart
                        : bodyPartName(
                            AppLocalizations.of(context), _ctl.bodyPart!),
                    active: _ctl.bodyPart != null,
                    onTap: () => _pick(
                        _bodyPartOptions,
                        _ctl.bodyPart,
                        (v) => _ctl.chooseBodyPart(v),
                        (code) =>
                            bodyPartName(AppLocalizations.of(context), code)),
                  ),
                  const SizedBox(width: 8),
                  _chip(
                    label: _ctl.equipment == null
                        ? AppLocalizations.of(context).exercisesEquipment
                        : equipmentName(
                            AppLocalizations.of(context), _ctl.equipment!),
                    active: _ctl.equipment != null,
                    onTap: () => _pick(
                        _equipmentOptions,
                        _ctl.equipment,
                        (v) => _ctl.chooseEquipment(v),
                        (code) =>
                            equipmentName(AppLocalizations.of(context), code)),
                  ),
                  if (_ctl.bodyPart != null || _ctl.equipment != null) ...[
                    const SizedBox(width: 8),
                    _chip(
                      label: AppLocalizations.of(context).exercisesClear,
                      active: false,
                      onTap: () => _ctl.clearFilters(),
                    ),
                  ],
                ],
              ),
            ),
            if (_ctl.loading)
              const Padding(
                padding: EdgeInsets.only(top: 4),
                child: LinearProgressIndicator(
                    minHeight: 2,
                    backgroundColor: AppColors.surfaceDeep,
                    color: AppColors.red),
              ),
            Expanded(
              child: _ctl.error != null
                  ? Center(
                      child: Text(AppLocalizations.of(context).exercisesError,
                          style: AppTypography.bodyText
                              .copyWith(color: AppColors.textSecondary)))
                  : _ctl.rows.isEmpty
                      ? Center(
                          child: Text(
                              AppLocalizations.of(context).exercisesEmpty,
                              style: AppTypography.bodyText
                                  .copyWith(color: AppColors.textSecondary)))
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 10, 16, 20),
                          itemCount: _ctl.rows.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 8),
                          itemBuilder: (context, i) => _row(_ctl.rows[i]),
                        ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _row(CatalogueExercise e) => ExerciseRow(
        exercise: e,
        onTap: () => widget.onOpen?.call(e),
      );

  Widget _chip(
      {required String label,
      required bool active,
      required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: active ? AppColors.wine : AppColors.surface,
          borderRadius: BorderRadius.circular(10),
          border:
              Border.all(color: active ? AppColors.red : AppColors.hairline),
        ),
        child: Row(
          children: [
            Text(label,
                style: AppTypography.label.copyWith(
                    fontSize: 12,
                    color: active
                        ? AppColors.textPrimary
                        : AppColors.textSecondary)),
            const SizedBox(width: 4),
            Icon(Icons.keyboard_arrow_down,
                size: 15, color: active ? AppColors.red : AppColors.textDim),
          ],
        ),
      ),
    );
  }

  Future<void> _pick(List<String> options, String? current,
      void Function(String?) set, String Function(String) label) async {
    final chosen = await showModalBottomSheet<String?>(
      context: context,
      backgroundColor: AppColors.sheet,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(18))),
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.symmetric(vertical: 8),
          children: [
            ListTile(
              title: Text(AppLocalizations.of(context).exercisesAny,
                  style: AppTypography.bodyText
                      .copyWith(color: AppColors.textSecondary)),
              onTap: () => Navigator.pop(context, null),
            ),
            for (final o in options)
              ListTile(
                title: Text(label(o), style: AppTypography.bodyText),
                trailing: o == current
                    ? const Icon(Icons.check, size: 18, color: AppColors.red)
                    : null,
                onTap: () => Navigator.pop(context, o),
              ),
          ],
        ),
      ),
    );
    set(chosen);
    await _ctl.load();
  }
}

/// EN / ع in the header. Changing it writes the choice down and rebuilds the
/// app at the root, so direction, fonts and formatting all follow at once.
class _LanguageSwitch extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final controller = LocaleScope.maybeOf(context);
    final current = Localizations.localeOf(context).languageCode;
    if (controller == null) return const SizedBox.shrink();
    Widget item(String code, String label) {
      final active = code == current;
      return GestureDetector(
        onTap: () => controller.set(Locale(code)),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
          decoration: BoxDecoration(
            color: active ? AppColors.wine : Colors.transparent,
            borderRadius: BorderRadius.circular(7),
            border:
                Border.all(color: active ? AppColors.red : AppColors.hairline),
          ),
          child: Text(label,
              style: AppTypography.label.copyWith(
                  fontSize: 11.5,
                  color: active
                      ? AppColors.textPrimary
                      : AppColors.textSecondary)),
        ),
      );
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        item('en', 'EN'),
        const SizedBox(width: 4),
        item('ar', 'ع'),
      ],
    );
  }
}
