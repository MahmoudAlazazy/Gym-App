import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';

import '../../../../core/di/app_scope.dart';
import '../../../../core/services/photo_picker.dart';
import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/coach_field.dart';
import '../../../../core/ui/widgets/load_states.dart';
import '../../../../core/ui/widgets/primary_button.dart';
import '../../../../core/ui/widgets/screen_header.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../../../core/ui/widgets/section_card.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../data/meals_repository.dart';
import '../../domain/coach_meal.dart';
import '../meals_cubit.dart';
import '../../../../core/observability/app_log.dart';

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

  Uint8List? _photoBytes;
  String? _photoPath;
  int? _sourceFdcId;
  bool _saving = false;
  bool _lookingUp = false;
  String? _existingPhotoUrl;

  @override
  void initState() {
    super.initState();
    final meal = widget.meal;
    if (meal != null) {
      _nameAr.text = meal.nameAr ?? '';
      _nameEn.text = meal.nameEn;
      _kcal.text = _trim(meal.kcal);
      _protein.text = _trim(meal.proteinG);
      _carbs.text = _trim(meal.carbsG);
      _fat.text = _trim(meal.fatG);
      _barcode.text = meal.barcode ?? '';
      _photoPath = meal.photoPath;
      _sourceFdcId = meal.sourceFdcId;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final path = _photoPath;
    if (path == null || path.isEmpty || _existingPhotoUrl != null) return;
    widget.repository.photoUrl(path).then((url) {
      if (mounted) setState(() => _existingPhotoUrl = url);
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
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    final l = AppLocalizations.of(context);
    try {
      final photo = await PhotoPickerService.pick();
      if (photo == null || !mounted) return;
      setState(() => _photoBytes = photo.bytes);
      _pendingExtension = photo.extension;
    } catch (error, stack) {
      AppLog.warn('meal_editor_screen', error, stack);
      if (!mounted) return;
      _toast(l.photoFailed);
    }
  }

  String _pendingExtension = 'jpg';

  Future<void> _lookUpBarcode() async {
    final l = AppLocalizations.of(context);
    final code = _barcode.text.trim();
    if (code.isEmpty) return;
    setState(() => _lookingUp = true);
    try {
      final product = await AppScope.of(context).barcode.byBarcode(code);
      if (!mounted) return;
      if (product == null) {
        _toast(l.barcodeNotFound);
        return;
      }
      setState(() {
        _barcode.text = product.barcode;
        final looksArabic = RegExp(r'[\u0600-\u06FF]').hasMatch(product.name);
        if (looksArabic) {
          _nameAr.text = product.name;
          if (_nameEn.text.trim().isEmpty) _nameEn.text = product.name;
        } else {
          _nameEn.text = product.name;
        }
        if (product.kcalPer100g != null) {
          _kcal.text = _trim(product.kcalPer100g);
        }
        if (product.proteinPer100g != null) {
          _protein.text = _trim(product.proteinPer100g);
        }
        if (product.carbsPer100g != null) {
          _carbs.text = _trim(product.carbsPer100g);
        }
        if (product.fatPer100g != null) {
          _fat.text = _trim(product.fatPer100g);
        }
      });
    } catch (error, stack) {
      AppLog.warn('meal_editor_screen', error, stack);
      if (!mounted) return;
      _toast(l.barcodeFailed);
    } finally {
      if (mounted) setState(() => _lookingUp = false);
    }
  }

  Future<void> _pickFromCatalogue() async {
    final food = await showModalBottomSheet<CatalogueFood>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.sheet,
      builder: (_) => const _CatalogueSheet(),
    );
    if (food == null || !mounted) return;
    setState(() {
      _nameEn.text = food.nameEn;
      if (food.nameAr != null && food.nameAr!.trim().isNotEmpty) {
        _nameAr.text = food.nameAr!;
      }
      _kcal.text = _trim(food.kcal);
      _protein.text = _trim(food.proteinG);
      _carbs.text = _trim(food.carbsG);
      _fat.text = _trim(food.fatG);
      _sourceFdcId = food.fdcId;
    });
  }

  Future<void> _save() async {
    final l = AppLocalizations.of(context);
    final nameEn = _nameEn.text.trim();
    final nameAr = _nameAr.text.trim();
    if (nameEn.isEmpty && nameAr.isEmpty) {
      _toast(l.mealNameRequired);
      return;
    }
    final kcal = double.tryParse(_kcal.text.trim().replaceAll(',', '.'));
    if (kcal == null) {
      _toast(l.kcalRequired);
      return;
    }
    setState(() => _saving = true);
    try {
      var photoPath = _photoPath;
      final bytes = _photoBytes;
      if (bytes != null) {
        photoPath = await widget.repository
            .uploadPhoto(bytes: bytes, extension: _pendingExtension);
      }
      await widget.repository.saveMeal(CoachMealDraft(
        id: widget.meal?.id,
        nameEn: nameEn.isEmpty ? nameAr : nameEn,
        nameAr: nameAr,
        kcal: kcal,
        proteinG: double.tryParse(_protein.text.trim().replaceAll(',', '.')),
        carbsG: double.tryParse(_carbs.text.trim().replaceAll(',', '.')),
        fatG: double.tryParse(_fat.text.trim().replaceAll(',', '.')),
        photoPath: (photoPath?.isEmpty ?? true) ? null : photoPath,
        barcode: _barcode.text.trim().isEmpty ? null : _barcode.text.trim(),
        sourceFdcId: _sourceFdcId,
      ));
      if (!mounted) return;
      _toast(l.mealSaved);
      Navigator.of(context).pop(true);
    } catch (error, stack) {
      AppLog.warn('meal_editor_screen', error, stack);
      if (!mounted) return;
      setState(() => _saving = false);
      _toast(l.saveFailed);
    }
  }

  Future<void> _delete() async {
    final l = AppLocalizations.of(context);
    final meal = widget.meal;
    if (meal == null) return;
    try {
      await widget.repository.deleteMeal(meal.id);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (error, stack) {
      AppLog.warn('meal_editor_screen', error, stack);
      if (!mounted) return;
      _toast(l.saveFailed);
    }
  }

  void _toast(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: ScriptText(message)));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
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
                  _photoCard(context, l),
                  const SizedBox(height: 14),
                  CoachField(
                      key: const ValueKey<String>('meal-name-ar'),
                      label: l.nameAr,
                      controller: _nameAr,
                      hint: l.nameAr),
                  const SizedBox(height: 12),
                  CoachField(
                      key: const ValueKey<String>('meal-name-en'),
                      label: l.nameEn,
                      controller: _nameEn,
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
                  SectionCard(
                    title: l.barcodeLabel,
                    child: Column(
                      children: [
                        CoachField(
                          label: l.barcodeLabel,
                          controller: _barcode,
                          keyboardType: TextInputType.number,
                          hint: '6221034100706',
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: _lookingUp ? null : _lookUpBarcode,
                                style: OutlinedButton.styleFrom(
                                  side: const BorderSide(
                                      color: AppColors.hairlineStrong),
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 13),
                                  shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12)),
                                ),
                                icon: _lookingUp
                                    ? const SizedBox(
                                        width: 14,
                                        height: 14,
                                        child: CircularProgressIndicator(
                                            strokeWidth: 1.6,
                                            color: AppColors.red),
                                      )
                                    : const Icon(Icons.qr_code_scanner_rounded,
                                        size: 17,
                                        color: AppColors.textSecondary),
                                label: ScriptText(l.barcodeLookup,
                                    style: AppTypography.label
                                        .copyWith(fontSize: 12.5)),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: _pickFromCatalogue,
                                style: OutlinedButton.styleFrom(
                                  side: const BorderSide(
                                      color: AppColors.hairlineStrong),
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 13),
                                  shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12)),
                                ),
                                icon: const Icon(Icons.menu_book_outlined,
                                    size: 17, color: AppColors.textSecondary),
                                label: ScriptText(l.fromCatalogue,
                                    style: AppTypography.label
                                        .copyWith(fontSize: 12.5)),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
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
                onPressed: _saving ? null : _save,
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
  int _photoDecodeWidth(BuildContext context) =>
      (MediaQuery.of(context).size.width *
              MediaQuery.of(context).devicePixelRatio)
          .round();

  Widget _photoCard(BuildContext context, AppLocalizations l) {
    final bytes = _photoBytes;
    final url = _existingPhotoUrl;
    return GestureDetector(
      onTap: _pickPhoto,
      behavior: HitTestBehavior.opaque,
      child: Container(
        height: 168,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.hairline),
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (bytes != null)
              Image.memory(bytes,
                  fit: BoxFit.cover, cacheWidth: _photoDecodeWidth(context))
            else if (url != null)
              CachedNetworkImage(
                  imageUrl: url,
                  fit: BoxFit.cover,
                  memCacheWidth: _photoDecodeWidth(context),
                  placeholder: (context, url) =>
                      const ColoredBox(color: AppColors.surfaceDeep),
                  // A picture that will not load leaves the card that asks for
                  // one: the framework's red X and its English error line are
                  // not something a coach should ever be shown.
                  errorWidget: (context, url, error) => const ColoredBox(
                        color: AppColors.surfaceDeep,
                        child: Center(
                          child: Icon(Icons.add_a_photo_outlined,
                              size: 30, color: AppColors.textDim),
                        ),
                      ))
            else
              const ColoredBox(
                color: AppColors.surfaceDeep,
                child: Center(
                  child: Icon(Icons.add_a_photo_outlined,
                      size: 30, color: AppColors.textDim),
                ),
              ),
            Positioned(
              left: 12,
              bottom: 12,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                decoration: BoxDecoration(
                  color: const Color(0xCC050505),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.hairlineStrong),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.photo_camera_outlined,
                        size: 14, color: Colors.white),
                    const SizedBox(width: 7),
                    ScriptText(
                      (bytes == null && url == null)
                          ? l.addPhoto
                          : l.changePhoto,
                      style: AppTypography.label.copyWith(fontSize: 11.5),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static String _trim(double? value) {
    if (value == null) return '';
    return value == value.roundToDouble()
        ? '${value.round()}'
        : value.toStringAsFixed(1);
  }
}

/// The shared food catalogue, searched by name in either language.
class _CatalogueSheet extends StatefulWidget {
  const _CatalogueSheet();

  @override
  State<_CatalogueSheet> createState() => _CatalogueSheetState();
}

class _CatalogueSheetState extends State<_CatalogueSheet> {
  List<CatalogueFood> _foods = const [];
  bool _loading = true;
  Object? _failure;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_loading) return;
    _search('');
  }

  Future<void> _search(String query) async {
    try {
      final foods = await AppScope.of(context).meals.searchCatalogue(query);
      if (!mounted) return;
      setState(() {
        _foods = foods;
        _loading = false;
        _failure = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _failure = error;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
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
                  onChanged: (value) {
                    setState(() => _loading = true);
                    _search(value);
                  },
                  style: AppTypography.label.copyWith(fontSize: 13.5),
                  decoration: InputDecoration(
                    hintText: l.catalogueSearch,
                    prefixIcon: const Icon(Icons.search_rounded,
                        size: 19, color: AppColors.textDim),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: _loading
                    ? const Center(
                        child: SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: AppColors.red),
                        ),
                      )
                    : _failure != null
                        ? LoadErrorState(
                            title: l.loadErrorTitle,
                            message: l.loadErrorBody,
                            retryLabel: l.retry,
                            onRetry: () {
                              setState(() => _loading = true);
                              _search('');
                            },
                          )
                        : _foods.isEmpty
                            ? Center(
                                child: ScriptText(l.catalogueEmpty,
                                    style: AppTypography.subtitle.copyWith(
                                        fontSize: 13,
                                        color: AppColors.textDim)),
                              )
                            : ListView.separated(
                                padding:
                                    const EdgeInsets.fromLTRB(18, 0, 18, 18),
                                itemCount: _foods.length,
                                separatorBuilder: (_, __) =>
                                    const Divider(height: 1),
                                itemBuilder: (context, index) {
                                  final food = _foods[index];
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
