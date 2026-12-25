part of 'meal_editor_screen.dart';

extension _MealEditorScreenStateSections on _MealEditorScreenState {
  Future<void> _pickPhoto() async {
    final l = AppLocalizations.of(context);
    try {
      final photo = await PhotoPickerService.pick();
      if (photo == null || !mounted) return;
      _cubit.pickPhoto(photo.bytes, photo.extension);
    } catch (_) {
      if (!mounted) return;
      _toast(l.photoFailed);
    }
  }

  Future<void> _lookUpBarcode() async {
    final l = AppLocalizations.of(context);
    final message = await _cubit.lookUpBarcode(
      _barcode.text,
      lookup: (code) => mealsContainer<BarcodeLookup>().byBarcode(code),
      notFoundMessage: l.barcodeNotFound,
      failedMessage: l.barcodeFailed,
    );
    if (!mounted || message == null) return;
    _toast(message);
  }

  Future<void> _pickFromCatalogue() async {
    final food = await showModalBottomSheet<CatalogueFood>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.sheet,
      builder: (_) => const _CatalogueSheet(),
    );
    if (food == null || !mounted) return;
    _cubit.applyCatalogue(food);
  }

  Future<void> _save() async {
    final l = AppLocalizations.of(context);
    final outcome = await _cubit.save(widget.repository);
    if (!mounted) return;
    switch (outcome) {
      case MealSaveOutcome.saved:
        _toast(l.mealSaved);
        Navigator.of(context).pop(true);
      case MealSaveOutcome.needsName:
        _toast(l.mealNameRequired);
      case MealSaveOutcome.needsCalories:
        _toast(l.kcalRequired);
      case MealSaveOutcome.failed:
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
}
