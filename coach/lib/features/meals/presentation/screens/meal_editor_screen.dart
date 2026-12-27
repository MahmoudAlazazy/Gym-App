
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/barcode_lookup.dart';
import '../../data/meals_repository.dart';
import '../../di/meals_module.dart';
import '../../../../core/services/photo_picker.dart';
import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/coach_field.dart';
import '../../../../core/ui/widgets/load_states.dart';
import '../../../../core/ui/widgets/primary_button.dart';
import '../../../../core/ui/widgets/screen_header.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../../nutrition/food_category.dart';
import '../../../../core/ui/widgets/section_card.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../data/meals_repository.dart';
import '../../domain/coach_meal.dart';
import '../meal_editor_cubit.dart';
import '../meals_cubit.dart';
import '../widgets/meal_barcode_card.dart';
import '../widgets/meal_photo_card.dart';

part 'meal_editor_screen_sections.dart';

/// Writes one meal: a name, its numbers, a photo, and where the numbers came
/// from — the catalogue, a barcode scan, or the coach's own entry.
class MealEditorScreen extends StatefulWidget {
  const MealEditorScreen(
      {super.key, required this.repository, this.meal, this.controller});

  final MealsRepository repository;
  final CoachMeal? meal;
  final MealsCubit? controller;

  @override
  State<MealEditorScreen> createState() => _MealEditorScreenState();
}

class _MealEditorScreenState extends State<MealEditorScreen> {
  final _nameAr = TextEditingController();
  final _nameEn = TextEditingController();
  final _kcal = TextEditingController();
  final _protein = TextEditingController();
  final _carbs = TextEditingController();
  final _fat = TextEditingController();
  final _barcode = TextEditingController();

  late final MealEditorCubit _cubit = MealEditorCubit(meal: widget.meal);

  @override
  void initState() {
    super.initState();
    _mirror(_cubit.state);
    _cubit.stream.listen(_mirror);
  }

  /// The fields mirror the draft: typing writes to the cubit, and a lookup or a
  /// catalogue row writes back through here. A field that already holds the
  /// value is left alone, so the cursor is never moved while he types.
  void _mirror(MealEditorState state) {
    void put(TextEditingController field, String value) {
      if (field.text != value) field.text = value;
    }

    put(_nameAr, state.nameAr);
    put(_nameEn, state.nameEn);
    put(_kcal, state.kcal);
    put(_protein, state.protein);
    put(_carbs, state.carbs);
    put(_fat, state.fat);
    put(_barcode, state.barcode);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final path = _cubit.state.photoPath;
    if (path == null || path.isEmpty || _cubit.state.existingPhotoUrl != null) return;
    widget.repository.photoUrl(path).then((url) {
      if (mounted && url != null) _cubit.setExistingPhotoUrl(url);
    }).catchError((Object _) => null);
  }

  @override
  void dispose() {
    _nameAr.dispose();
    _nameEn.dispose();
    _kcal.dispose();
    _protein.dispose();
    _carbs.dispose();
    _fat.dispose();
    _barcode.dispose();
    _cubit.close();
    super.dispose();
  }

  void _toast(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: ScriptText(message)));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return BlocBuilder<MealEditorCubit, MealEditorState>(
      bloc: _cubit,
      builder: (context, state) => _screen(l, state),
    );
  }

  Widget _screen(AppLocalizations l, MealEditorState state) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 6, 16, 6),
              child: Row(
                children: [
                  BackChevron(onTap: () => Navigator.of(context).maybePop()),
                  const SizedBox(width: 4),
                  Expanded(
                    child: ScriptText(
                      widget.meal == null ? l.newMeal : l.editMeal,
                      style: AppTypography.screenTitleFor(
                              Directionality.of(context))
                          .copyWith(fontSize: 23),
                    ),
                  ),
                  if (widget.meal != null)
                    IconButton(
                      onPressed: _delete,
                      tooltip: l.commonDelete,
                      icon: const Icon(Icons.delete_outline,
                          size: 20, color: AppColors.textDim),
                    ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                children: [
                  MealPhotoCard(
                      bytes: state.photoBytes,
                      url: state.existingPhotoUrl,
                      onTap: _pickPhoto),
                  const SizedBox(height: 14),
                  CoachField(
                      key: const ValueKey<String>('meal-name-ar'),
                      label: l.nameAr,
                      controller: _nameAr,
                      onChanged: _cubit.setNameAr,
                      hint: l.nameAr),
                  const SizedBox(height: 12),
                  CoachField(
                      key: const ValueKey<String>('meal-name-en'),
                      label: l.nameEn,
                      controller: _nameEn,
                      onChanged: _cubit.setNameEn,
                      hint: l.mealNameHint),
                  const SizedBox(height: 14),
                  SectionCard(
                    title: l.nutritionNumbers,
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: CoachField(
                                key: const ValueKey<String>('meal-kcal'),
                                label: l.kcalLabel,
                                controller: _kcal,
                                onChanged: _cubit.setKcal,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                        decimal: true),
                                hint: '620',
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: CoachField(
                                label: l.proteinLabel,
                                controller: _protein,
                                onChanged: _cubit.setProtein,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                        decimal: true),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: CoachField(
                                label: l.carbsLabel,
                                controller: _carbs,
                                onChanged: _cubit.setCarbs,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                        decimal: true),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: CoachField(
                                label: l.fatLabel,
                                controller: _fat,
                                onChanged: _cubit.setFat,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                        decimal: true),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  MealBarcodeCard(
                    controller: _barcode,
                    onChanged: _cubit.setBarcode,
                    lookingUp: state.lookingUp,
                    onLookUp: _lookUpBarcode,
                    onPickCatalogue: _pickFromCatalogue,
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      const Icon(Icons.info_outline,
                          size: 13, color: AppColors.textDim),
                      const SizedBox(width: 7),
                      Expanded(
                        child: ScriptText(l.dataCredits,
                            style: AppTypography.caption.copyWith(
                                fontSize: 10,
                                height: 1.5,
                                color: AppColors.textDim)),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 14),
              child: PrimaryButton(
                label: l.commonSave,
                onPressed: state.saving ? null : _save,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// The card is as wide as the screen and 168 tall, so that is the most the
  /// screen can show: decoding the camera's own resolution holds ~48 MB of
  /// pixels for one preview.
}

/// The shared food catalogue, searched by name in either language.
class _CatalogueSheet extends StatefulWidget {
  const _CatalogueSheet();

  @override
  State<_CatalogueSheet> createState() => _CatalogueSheetState();
}

class _CatalogueSheetState extends State<_CatalogueSheet> {
  late final CatalogueSearchCubit _cubit =
      CatalogueSearchCubit(search: mealsContainer<MealsRepository>().searchCatalogue);
  bool _asked = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_asked) return;
    _asked = true;
    // The catalogue's own page and one page per shelf, before he types.
    _cubit.loadPool();
  }

  @override
  void dispose() {
    _cubit.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return BlocBuilder<CatalogueSearchCubit, CatalogueSearchState>(
      bloc: _cubit,
      builder: (context, state) => _sheet(l, state),
    );
  }

  /// The shelves: one row, "all" first. Picking one narrows the rows already on
  /// the phone, so it is instant and asks the server nothing.
  Widget _shelves(AppLocalizations l, CatalogueSearchState state) => SizedBox(
        height: 34,
        child: ListView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 18),
          children: [
            _shelfChip(l.foodCatAll, 'all', state.shelf),
            for (final shelf in FoodCategory.shelves)
              _shelfChip(shelf.label(l), shelf.id, state.shelf),
          ],
        ),
      );

  Widget _shelfChip(String label, String id, String shelf) {
    final picked = shelf == id;
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 6),
      child: GestureDetector(
        onTap: () => _cubit.selectShelf(id),
        behavior: HitTestBehavior.opaque,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 11),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: picked ? AppColors.red : AppColors.surfaceAlt,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: picked ? AppColors.red : AppColors.hairline),
          ),
          child: ScriptText(
            label,
            style: AppTypography.caption.copyWith(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: picked ? Colors.white : AppColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }

  Widget _sheet(AppLocalizations l, CatalogueSearchState state) {
    return Padding(
      padding:
          EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: MediaQuery.of(context).size.height * 0.72,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 14, 18, 10),
                child: ScriptText(l.catalogueTitle,
                    style:
                        AppTypography.screenTitleFor(Directionality.of(context))
                            .copyWith(fontSize: 21)),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: TextField(
                  onChanged: _cubit.run,
                  style: AppTypography.label.copyWith(fontSize: 13.5),
                  decoration: InputDecoration(
                    hintText: l.catalogueSearch,
                    prefixIcon: const Icon(Icons.search_rounded,
                        size: 19, color: AppColors.textDim),
                  ),
                ),
              ),
              _shelves(l, state),
              const SizedBox(height: 12),
              Expanded(
                child: state.loading
                    ? const Center(
                        child: SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: AppColors.red),
                        ),
                      )
                    : state.failure != null
                        ? LoadErrorState(
                            title: l.loadErrorTitle,
                            message: l.loadErrorBody,
                            retryLabel: l.retry,
                            onRetry: _cubit.loadPool,
                          )
                        : state.foods.isEmpty
                            ? Center(
                                child: ScriptText(l.catalogueEmpty,
                                    style: AppTypography.subtitle.copyWith(
                                        fontSize: 13,
                                        color: AppColors.textDim)),
                              )
                            : ListView.separated(
                                padding:
                                    const EdgeInsets.fromLTRB(18, 0, 18, 18),
                                itemCount: state.foods.length,
                                separatorBuilder: (_, __) =>
                                    const Divider(height: 1),
                                itemBuilder: (context, index) {
                                  final food = state.foods[index];
                                  return ListTile(
                                    contentPadding: EdgeInsets.zero,
                                    onTap: () =>
                                        Navigator.of(context).pop(food),
                                    title: ScriptText(
                                        food.nameAr?.trim().isNotEmpty == true
                                            ? food.nameAr!
                                            : food.nameEn,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: AppTypography.label
                                            .copyWith(fontSize: 13.5)),
                                    subtitle: ScriptText(
                                      '${food.nameEn} · ${food.kcal.round()} ${l.kcalLabel} ${l.per100g}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppTypography.caption
                                          .copyWith(fontSize: 10),
                                    ),
                                  );
                                },
                              ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
