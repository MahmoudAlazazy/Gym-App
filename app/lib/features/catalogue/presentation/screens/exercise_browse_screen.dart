import 'package:flutter/material.dart';
import 'package:gym_app/core/ui/widgets/forward_arrow.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';
import '../../../../core/i18n/locale_scope.dart';
import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../domain/entities/catalogue_exercise.dart';
import '../../domain/usecases/browse_catalogue.dart';
import '../exercise_terms.dart';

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
  });

  final List<CatalogueExercise> exercises;
  final BrowseCatalogue? browse;
  final void Function(CatalogueExercise exercise)? onOpen;

  @override
  State<ExerciseBrowseScreen> createState() => _ExerciseBrowseScreenState();
}

class _ExerciseBrowseScreenState extends State<ExerciseBrowseScreen> {
  final _search = TextEditingController();
  List<CatalogueExercise> _rows = const [];
  String? _bodyPart;
  String? _equipment;
  bool _loading = false;
  String? _error;

  bool get _live => widget.browse != null;

  @override
  void initState() {
    super.initState();
    _rows = widget.exercises;
    _search.addListener(_load);
    // Open with the list, not with an empty screen that waits for a keystroke.
    // The read is cache-first, so a second visit paints the previous rows while
    // the fresh copy is on its way.
    if (_live) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _load();
      });
    }
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (!_live) {
      final q = _search.text.trim().toLowerCase();
      setState(() {
        _rows = widget.exercises.where((e) {
          final matchesText = q.isEmpty || e.name.toLowerCase().contains(q);
          final matchesPart = _bodyPart == null || e.bodyPart == _bodyPart;
          final matchesKit = _equipment == null || e.equipment == _equipment;
          return matchesText && matchesPart && matchesKit;
        }).toList();
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final rows = await widget.browse!(
        query: _search.text,
        bodyPart: _bodyPart,
        equipment: _equipment,
      );
      if (!mounted) return;
      setState(() {
        _rows = rows;
        _loading = false;
      });
    } catch (e, stack) {
      // The user sees one sentence; the cause goes to the log so a failure can
      // be diagnosed instead of disappearing into a spinner.
      debugPrint('[catalogue] browse failed: $e');
      debugPrintStack(stackTrace: stack, maxFrames: 6);
      if (!mounted) return;
      setState(() {
        _error = 'Could not load the catalogue.'; // replaced at render time
        _loading = false;
      });
    }
  }

  List<String> get _bodyParts {
    final set = <String>{for (final e in widget.exercises) e.bodyPart};
    final list = set.toList()..sort();
    return list;
  }

  List<String> get _equipmentOptions {
    final set = <String>{for (final e in widget.exercises) e.equipment};
    final list = set.toList()..sort();
    return list;
  }

  @override
  Widget build(BuildContext context) {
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
                      AppLocalizations.of(context).exercisesShown(_rows.length),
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
                    label: _bodyPart == null
                        ? AppLocalizations.of(context).exercisesBodyPart
                        : bodyPartName(AppLocalizations.of(context), _bodyPart!),
                    active: _bodyPart != null,
                    onTap: () => _pick(_bodyParts, _bodyPart,
                        (v) => setState(() => _bodyPart = v)),
                  ),
                  const SizedBox(width: 8),
                  _chip(
                    label: _equipment == null
                        ? AppLocalizations.of(context).exercisesEquipment
                        : equipmentName(AppLocalizations.of(context), _equipment!),
                    active: _equipment != null,
                    onTap: () => _pick(_equipmentOptions, _equipment,
                        (v) => setState(() => _equipment = v)),
                  ),
                  if (_bodyPart != null || _equipment != null) ...[
                    const SizedBox(width: 8),
                    _chip(
                      label: AppLocalizations.of(context).exercisesClear,
                      active: false,
                      onTap: () => setState(() {
                        _bodyPart = null;
                        _equipment = null;
                      }),
                    ),
                  ],
                ],
              ),
            ),
            if (_loading)
              const Padding(
                padding: EdgeInsets.only(top: 4),
                child: LinearProgressIndicator(
                    minHeight: 2,
                    backgroundColor: AppColors.surfaceDeep,
                    color: AppColors.red),
              ),
            Expanded(
              child: _error != null
                  ? Center(
                      child: Text(AppLocalizations.of(context).exercisesError,
                          style: AppTypography.bodyText
                              .copyWith(color: AppColors.textSecondary)))
                  : _rows.isEmpty
                      ? Center(
                          child: Text(
                              AppLocalizations.of(context).exercisesEmpty,
                              style: AppTypography.bodyText
                                  .copyWith(color: AppColors.textSecondary)))
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 10, 16, 20),
                          itemCount: _rows.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 8),
                          itemBuilder: (context, i) => _row(_rows[i]),
                        ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _row(CatalogueExercise e) {
    final arabic = Localizations.localeOf(context).languageCode == 'ar';
    return GestureDetector(
      onTap: () => widget.onOpen?.call(e),
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 11, 12, 11),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.hairline),
        ),
        child: Row(
          children: [
            _still(context, e),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ScriptText(e.displayName(arabic: arabic),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.title.copyWith(fontSize: 15)),
                  const SizedBox(height: 5),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      if (e.targetMuscleFor(arabic: arabic) != null)
                        _tag(e.targetMuscleFor(arabic: arabic)!),
                      _tag(e.equipmentFor(arabic: arabic)),
                      _tag(e.bodyPartFor(arabic: arabic)),
                    ],
                  ),
                ],
              ),
            ),
            const DrillChevron( size: 18, color: AppColors.textDim),
          ],
        ),
      ),
    );
  }

  /// The catalogue's own still for the exercise, at row size. A row whose
  /// picture cannot load keeps its frame and its words rather than collapsing
  /// or showing a broken box.
  Widget _still(BuildContext context, CatalogueExercise e) {
    final url = e.mediaUrl;
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: Container(
        width: 52,
        height: 52,
        color: AppColors.surfaceAlt,
        child: url == null
            ? const Icon(Icons.fitness_center_rounded, size: 20, color: AppColors.textDim)
            : Image.network(
                url,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const Icon(Icons.fitness_center_rounded,
                    size: 20, color: AppColors.textDim),
              ),
      ),
    );
  }

  Widget _tag(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
      decoration: BoxDecoration(
        color: AppColors.surfaceAlt,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: AppColors.hairline),
      ),
      child: Text(text,
          style: AppTypography.caption
              .copyWith(fontSize: 10.5, color: AppColors.textSecondary)),
    );
  }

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

  Future<void> _pick(
      List<String> options, String? current, void Function(String?) set) async {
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
                title: Text(o, style: AppTypography.bodyText),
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
    await _load();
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
