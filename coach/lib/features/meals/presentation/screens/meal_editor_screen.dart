import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/barcode_lookup.dart';
import '../../data/meals_repository.dart';
import '../../di/meals_module.dart';
import '../../../../core/services/photo_picker.dart';
import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/load_states.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../../nutrition/food_category.dart';
import '../../../../l10n/generated/app_localizations.dart';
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
    if (path == null || path.isEmpty || _cubit.state.existingPhotoUrl != null)
      return;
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
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 10),
              child: _header(l),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
                children: [
                  MealPhotoCard(
                      bytes: state.photoBytes,
                      url: state.existingPhotoUrl,
                      onTap: _pickPhoto),
                  const SizedBox(height: 14),
                  _mealInformationCard(l),
                  const SizedBox(height: 14),
                  _nutritionCard(l),
                  const SizedBox(height: 14),
                  MealBarcodeCard(
                    controller: _barcode,
                    onChanged: _cubit.setBarcode,
                    lookingUp: state.lookingUp,
                    onLookUp: _lookUpBarcode,
                    onPickCatalogue: _pickFromCatalogue,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      const Icon(Icons.info_outline,
                          size: 12, color: AppColors.textDim),
                      const SizedBox(width: 7),
                      Expanded(
                        child: ScriptText(l.dataCredits,
                            style: AppTypography.caption.copyWith(
                                fontSize: 9.5,
                                height: 1.45,
                                color: AppColors.textDim)),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 6, 12, 12),
              child: _saveButton(l, state),
            ),
          ],
        ),
      ),
    );
  }

  Widget _header(AppLocalizations l) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return Row(
      children: [
        GestureDetector(
          onTap: () => Navigator.of(context).maybePop(),
          behavior: HitTestBehavior.opaque,
          child: Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: AppColors.surfaceAlt,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.hairline),
            ),
            child: Icon(
                rtl ? Icons.arrow_forward_rounded : Icons.arrow_back_rounded,
                size: 18,
                color: Colors.white,
                textDirection: TextDirection.ltr),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ScriptText(widget.meal == null ? l.newMeal : l.editMeal,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.sectionTitle
                      .copyWith(fontSize: 19, fontWeight: FontWeight.w700)),
              const SizedBox(height: 2),
              ScriptText(l.newMealSubtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.caption
                      .copyWith(fontSize: 11.5, color: AppColors.textDim)),
            ],
          ),
        ),
        if (widget.meal != null)
          IconButton(
            onPressed: _delete,
            tooltip: l.commonDelete,
            icon: const Icon(Icons.delete_outline,
                size: 20, color: AppColors.textDim),
          )
        else
          const Icon(Icons.favorite_border_rounded,
              size: 26, color: AppColors.red),
      ],
    );
  }

  /// One card of the form: a red glyph, its title, and whatever the card holds.
  Widget _mealCard({
    required IconData icon,
    required String title,
    required Widget child,
    Widget? trailing,
  }) =>
      Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.hairline),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 18, color: AppColors.red),
                const SizedBox(width: 9),
                Expanded(
                  child: ScriptText(title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.sectionTitle
                          .copyWith(fontSize: 15, fontWeight: FontWeight.w700)),
                ),
                if (trailing != null) trailing,
              ],
            ),
            const SizedBox(height: 12),
            child,
          ],
        ),
      );

  Widget _mealField({
    Key? key,
    required TextEditingController controller,
    required String hint,
    ValueChanged<String>? onChanged,
    TextInputType? keyboardType,
    bool arabic = false,
    bool centered = false,
    double height = 44,
    double fontSize = 13.5,
  }) =>
      Container(
        key: key,
        height: height,
        alignment:
            centered ? Alignment.center : AlignmentDirectional.centerStart,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: AppColors.surfaceDeep,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.hairline),
        ),
        child: TextField(
          controller: controller,
          onChanged: onChanged,
          keyboardType: keyboardType,
          textAlign: centered ? TextAlign.center : TextAlign.start,
          textDirection: arabic ? TextDirection.rtl : null,
          style: AppTypography.bodyText.copyWith(
              fontSize: fontSize,
              fontWeight: centered ? FontWeight.w700 : FontWeight.w500),
          decoration: InputDecoration(
            isDense: true,
            border: InputBorder.none,
            contentPadding: EdgeInsets.zero,
            hintText: hint,
            hintStyle: AppTypography.bodyText.copyWith(
                fontSize: fontSize,
                fontWeight: FontWeight.w400,
                color: AppColors.placeholder),
          ),
        ),
      );

  Widget _mealInformationCard(AppLocalizations l) => _mealCard(
        icon: Icons.restaurant_rounded,
        title: l.mealInformation,
        child: Column(
          children: [
            _infoRow(
              badge: ScriptText('Aa',
                  style: AppTypography.label.copyWith(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: Colors.white)),
              label: l.nameAr,
              field: _mealField(
                key: const ValueKey<String>('meal-name-ar'),
                controller: _nameAr,
                hint: l.nameArHint,
                onChanged: _cubit.setNameAr,
                arabic: true,
              ),
            ),
            const SizedBox(height: 14),
            _infoRow(
              badge: const Icon(Icons.language_rounded,
                  size: 17, color: AppColors.red),
              label: l.nameEn,
              field: _mealField(
                key: const ValueKey<String>('meal-name-en'),
                controller: _nameEn,
                hint: l.nameEnHint,
                onChanged: _cubit.setNameEn,
              ),
            ),
          ],
        ),
      );

  Widget _infoRow({
    required Widget badge,
    required String label,
    required Widget field,
  }) =>
      Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 34,
            height: 34,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.surfaceDeep,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.hairline),
            ),
            child: badge,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsetsDirectional.only(top: 2, bottom: 6),
                  child: ScriptText(label,
                      maxLines: 1,
                      style: AppTypography.label.copyWith(
                          fontSize: 12.5, color: AppColors.textSecondary)),
                ),
                field,
              ],
            ),
          ),
        ],
      );

  Widget _nutritionCard(AppLocalizations l) => _mealCard(
        icon: Icons.local_fire_department_rounded,
        title: l.nutritionValues,
        trailing: _unitPill(l),
        child: Column(
          children: [
            Container(
              height: 56,
              padding: const EdgeInsetsDirectional.only(start: 10, end: 12),
              decoration: BoxDecoration(
                color: AppColors.surfaceDeep,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0x40E6171F)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: const BoxDecoration(
                        color: AppColors.redGlow, shape: BoxShape.circle),
                    child: const Icon(Icons.local_fire_department_rounded,
                        size: 18, color: AppColors.red),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      key: const ValueKey<String>('meal-kcal'),
                      controller: _kcal,
                      onChanged: _cubit.setKcal,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      style: AppTypography.bodyText
                          .copyWith(fontSize: 17, fontWeight: FontWeight.w600),
                      decoration: InputDecoration(
                        isDense: true,
                        border: InputBorder.none,
                        contentPadding: EdgeInsets.zero,
                        hintText: l.kcalExample,
                        hintStyle: AppTypography.bodyText.copyWith(
                            fontSize: 17,
                            fontWeight: FontWeight.w400,
                            color: AppColors.placeholder),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ScriptText(l.kcalUnit,
                      style: AppTypography.caption
                          .copyWith(fontSize: 12.5, color: AppColors.textDim)),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _macroColumn(l, Icons.fitness_center_rounded,
                      l.proteinLabel, _protein, _cubit.setProtein),
                ),
                _macroDivider(),
                Expanded(
                  child: _macroColumn(l, Icons.grass_rounded, l.carbsLabel,
                      _carbs, _cubit.setCarbs),
                ),
                _macroDivider(),
                Expanded(
                  child: _macroColumn(l, Icons.water_drop_rounded, l.fatLabel,
                      _fat, _cubit.setFat),
                ),
              ],
            ),
          ],
        ),
      );

  Widget _unitPill(AppLocalizations l) => PopupMenuButton<String>(
        padding: EdgeInsets.zero,
        tooltip: l.kcalLabel,
        color: AppColors.surfaceAlt,
        position: PopupMenuPosition.under,
        onSelected: (_) {},
        itemBuilder: (_) => [
          PopupMenuItem<String>(
            value: 'kcal',
            child: ScriptText(l.kcalLabel,
                style: AppTypography.label.copyWith(fontSize: 12)),
          ),
        ],
        child: Container(
          height: 30,
          padding: const EdgeInsetsDirectional.only(start: 11, end: 7),
          decoration: BoxDecoration(
            color: AppColors.surfaceDeep,
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: AppColors.hairline),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              ScriptText(l.kcalLabel,
                  maxLines: 1,
                  style: AppTypography.label
                      .copyWith(fontSize: 11.5, color: Colors.white)),
              const SizedBox(width: 4),
              const Icon(Icons.keyboard_arrow_down_rounded,
                  size: 16, color: AppColors.textSecondary),
            ],
          ),
        ),
      );

  Widget _macroColumn(AppLocalizations l, IconData icon, String label,
          TextEditingController controller, ValueChanged<String> onChanged) =>
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 15, color: AppColors.red),
              const SizedBox(width: 6),
              Expanded(
                child: ScriptText(label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.label.copyWith(
                        fontSize: 11.5, color: AppColors.textSecondary)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.surfaceDeep,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.hairline),
            ),
            child: TextField(
              controller: controller,
              onChanged: onChanged,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              textAlign: TextAlign.center,
              style: AppTypography.bodyText
                  .copyWith(fontSize: 13, fontWeight: FontWeight.w700),
              decoration: InputDecoration(
                isDense: true,
                isCollapsed: true,
                filled: false,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                disabledBorder: InputBorder.none,
                contentPadding: EdgeInsets.zero,
                hintText: '0',
                hintStyle: AppTypography.bodyText.copyWith(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textSecondary),
              ),
            ),
          ),
        ],
      );

  Widget _macroDivider() => Container(
        width: 1,
        height: 46,
        margin: const EdgeInsets.symmetric(horizontal: 8),
        color: AppColors.divider,
      );

  Widget _saveButton(AppLocalizations l, MealEditorState state) => Material(
        color: AppColors.red,
        borderRadius: BorderRadius.circular(24),
        child: InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: state.saving ? null : _save,
          child: SizedBox(
            height: 48,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.check_circle_rounded,
                    size: 20, color: Colors.white),
                const SizedBox(width: 8),
                ScriptText(l.commonSave,
                    style: AppTypography.label.copyWith(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: Colors.white)),
              ],
            ),
          ),
        ),
      );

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
  late final CatalogueSearchCubit _cubit = CatalogueSearchCubit(
      search: mealsContainer<MealsRepository>().searchCatalogue);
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
            border:
                Border.all(color: picked ? AppColors.red : AppColors.hairline),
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
