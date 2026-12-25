part of 'meal_editor_screen.dart';

extension _MealEditorScreenStateSections on _MealEditorScreenState {
  Future<void> _pickPhoto() async {
    final l = AppLocalizations.of(context);
    try {
      final photo = await PhotoPickerService.pick();
      if (photo == null || !mounted) return;
      setState(() => _photoBytes = photo.bytes);
      _pendingExtension = photo.extension;
    } catch (_) {
      if (!mounted) return;
      _toast(l.photoFailed);
    }
  }

  Future<void> _lookUpBarcode() async {
    final l = AppLocalizations.of(context);
    final code = _barcode.text.trim();
    if (code.isEmpty) return;
    setState(() => _lookingUp = true);
    try {
      final product = await mealsContainer<BarcodeLookup>().byBarcode(code);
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
          _kcal.text = writeMealNumber(product.kcalPer100g);
        }
        if (product.proteinPer100g != null) {
          _protein.text = writeMealNumber(product.proteinPer100g);
        }
        if (product.carbsPer100g != null) {
          _carbs.text = writeMealNumber(product.carbsPer100g);
        }
        if (product.fatPer100g != null) {
          _fat.text = writeMealNumber(product.fatPer100g);
        }
      });
    } catch (_) {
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
      _kcal.text = writeMealNumber(food.kcal);
      _protein.text = writeMealNumber(food.proteinG);
      _carbs.text = writeMealNumber(food.carbsG);
      _fat.text = writeMealNumber(food.fatG);
      _sourceFdcId = food.fdcId;
    });
  }

  Future<void> _save() async {
    final l = AppLocalizations.of(context);
    // The rules about what a meal needs, and how a typed number is read, are the
    // form's (meal_form.dart); this method only does what a screen does.
    final form = MealForm(
      id: widget.meal?.id,
      nameEn: _nameEn.text,
      nameAr: _nameAr.text,
      kcal: _kcal.text,
      protein: _protein.text,
      carbs: _carbs.text,
      fat: _fat.text,
      barcode: _barcode.text,
      photoPath: _photoPath,
      sourceFdcId: _sourceFdcId,
    );
    final problem = form.problem;
    if (problem != null) {
      _toast(switch (problem) {
        MealFormProblem.needsName => l.mealNameRequired,
        MealFormProblem.needsCalories => l.kcalRequired,
      });
      return;
    }
    setState(() => _saving = true);
    try {
      var uploaded = _photoPath;
      final bytes = _photoBytes;
      if (bytes != null) {
        uploaded = await widget.repository
            .uploadPhoto(bytes: bytes, extension: _pendingExtension);
      }
      await widget.repository.saveMeal(form.toDraft(uploadedPhotoPath: uploaded));
      if (!mounted) return;
      _toast(l.mealSaved);
      Navigator.of(context).pop(true);
    } catch (error, stack) {
      AppLog.warn('meal_editor', error, stack);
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
    } catch (_) {
      if (!mounted) return;
      _toast(l.saveFailed);
    }
  }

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
              NetworkPhoto(
                  url: url,
                  fit: BoxFit.cover,
                  decodeWidth: _photoDecodeWidth(context),
                  placeholder: const ColoredBox(color: AppColors.surfaceDeep),
                  // A picture that will not load leaves the card that asks for
                  // one: the framework's red X and its English error line are
                  // not something a coach should ever be shown.
                  fallback: const ColoredBox(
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
}

extension _CatalogueSheetStateSections on _CatalogueSheetState {
  Future<void> _search(String query) async {
    try {
      final foods = await mealsContainer<MealsRepository>().searchCatalogue(query);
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
}
