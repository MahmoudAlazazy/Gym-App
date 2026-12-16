import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/di/app_scope.dart';
import '../../core/network/api_client.dart';
import '../../core/network/api_config.dart';
import '../../core/ui/theme/app_colors.dart';
import '../../core/ui/theme/app_typography.dart';
import '../../core/ui/widgets/primary_button.dart';
import '../../core/ui/widgets/screen_header.dart';
import '../../core/ui/widgets/script_text.dart';
import '../../core/ui/widgets/section_card.dart';
import 'api_nutrition_repository.dart';
import 'nutrition_plan.dart';

/// The words this screen adds. Kept beside the screen rather than in the arb
/// files so the plan feature lands whole; both languages are here, so an English
/// build does not show Arabic.
class NutritionCopy {
  const NutritionCopy(this.ar);

  final bool ar;

  String get title => ar ? 'خطة غذائية' : 'Nutrition plan';
  String get planTitle => ar ? 'اسم الخطة' : 'Plan name';
  String get planNote => ar ? 'ملاحظات للعميل' : 'Notes for the client';
  String get addMeal => ar ? 'أضف وجبة' : 'Add a meal';
  String get mealName => ar ? 'اسم الوجبة' : 'Meal name';
  String get mealNote => ar ? 'تفاصيل الوجبة' : 'Meal details';
  String get addFood => ar ? 'أضف أكلة' : 'Add a food';
  String get searchFood => ar ? 'ابحث في كتالوج الأكل' : 'Search the food catalogue';
  String get grams => ar ? 'الكمية بالجرام' : 'Amount in grams';
  String get gramShort => ar ? 'جم' : 'g';
  String get send => ar ? 'ابعت الخطة للعميل' : 'Send the plan';
  String get resend => ar ? 'ابعت التعديل' : 'Send the update';
  String get saving => ar ? 'بيتحفظ...' : 'Saving...';
  String get savedDraft => ar ? 'اتحفظت كمسودة' : 'Saved as a draft';
  String get sentNow => ar ? 'الخطة اتبعتت للعميل' : 'The plan was sent';
  String get sent => ar ? 'متبعتة' : 'Sent';
  String get empty => ar ? 'لسه مفيش وجبات. ابدأ بإضافة وجبة.' : 'No meals yet. Start by adding one.';
  String get emptyMeal => ar ? 'مفيش أكل في الوجبة دي' : 'No foods in this meal yet';
  String get noFoods => ar ? 'مفيش نتايج' : 'No results';
  String get retry => ar ? 'حاول تاني' : 'Try again';
  String get loadFailed => ar ? 'مقدرتش أجيب الخطة' : 'The plan could not be read';
  String get kcal => ar ? 'سعرة' : 'kcal';
  String get protein => ar ? 'بروتين' : 'protein';
  String get carbs => ar ? 'كارب' : 'carbs';
  String get fat => ar ? 'دهون' : 'fat';
  String get per100 => ar ? 'لكل ١٠٠ جم' : 'per 100 g';
  String get save => ar ? 'احفظ' : 'Save';
  String get cancel => ar ? 'إلغاء' : 'Cancel';
  String get remove => ar ? 'امسح' : 'Remove';

  static NutritionCopy of(BuildContext context) =>
      NutritionCopy(Localizations.localeOf(context).languageCode == 'ar');
}

ApiNutritionRepository defaultNutritionRepository() => ApiNutritionRepository(ApiClient(
      tokenStore: AppScope.tokens,
      baseUrl: ApiConfig.normalizedBaseUrl,
    ));

/// One client's nutrition plan, built out of the food catalogue.
///
/// The coach names the plan, adds meals, searches the catalogue for the food in
/// each one and sets its amount; the running total sits above his thumb the whole
/// time. Saving keeps a draft, sending is what the client sees, and sending again
/// after an edit updates the plan he is already following.
class NutritionPlanScreen extends StatefulWidget {
  const NutritionPlanScreen({
    super.key,
    required this.clientId,
    required this.clientName,
    this.repository,
  });

  final String clientId;
  final String clientName;
  final ApiNutritionRepository? repository;

  @override
  State<NutritionPlanScreen> createState() => _NutritionPlanScreenState();
}

class _NutritionPlanScreenState extends State<NutritionPlanScreen> {
  late final ApiNutritionRepository _repo = widget.repository ?? defaultNutritionRepository();
  late final TextEditingController _title = TextEditingController();
  late final TextEditingController _note = TextEditingController();

  NutritionPlan? _plan;
  bool _loading = true;
  bool _busy = false;
  String? _error;
  String? _flash;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _title.dispose();
    _note.dispose();
    super.dispose();
  }

  static double round1(double value) => (value * 10).round() / 10;

  static double? scaled(double? per100, double grams) =>
      per100 == null ? null : round1(per100 * grams / 100);

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final existing = await _repo.forClient(widget.clientId);
      if (!mounted) return;
      setState(() {
        _plan = existing ??
            NutritionPlan(title: '${widget.clientName} — ${NutritionCopy.of(context).title}');
        _title.text = _plan!.title;
        _note.text = _plan!.note;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        // His words, not the exception's: a stack trace on screen is not a
        // message, and the retry beside it is the action that fixes it.
        _error = NutritionCopy.of(context).loadFailed;
        _loading = false;
      });
    }
  }

  Future<void> _commit({required bool send}) async {
    final plan = _plan;
    if (plan == null || _busy) return;
    setState(() {
      _busy = true;
      _flash = null;
    });
    final copy = NutritionCopy.of(context);
    try {
      plan.title = _title.text.trim().isEmpty ? plan.title : _title.text.trim();
      plan.note = _note.text.trim();
      plan.id ??= await _repo.create(clientId: widget.clientId, title: plan.title);
      final saved = await _repo.save(plan);
      if (send) await _repo.send(saved.id!);
      if (!mounted) return;
      setState(() {
        if (send) plan.status = 'sent';
        _flash = send ? copy.sentNow : copy.savedDraft;
        _busy = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        // His words, not the exception's: a stack trace on screen is not a
        // message, and the retry beside it is the action that fixes it.
        _error = NutritionCopy.of(context).loadFailed;
        _busy = false;
      });
    }
  }

  Future<void> _addMeal(NutritionCopy copy) async {
    final name = await _ask(copy.mealName, '');
    if (name == null || name.trim().isEmpty) return;
    setState(() => _plan!.meals.add(PlanMeal(name: name.trim())));
  }

  Future<void> _editMealNote(PlanMeal meal, NutritionCopy copy) async {
    final note = await _ask(copy.mealNote, meal.note, multiline: true);
    if (note == null) return;
    setState(() => meal.note = note.trim());
  }

  Future<void> _addFood(PlanMeal meal, NutritionCopy copy) async {
    final food = await showModalBottomSheet<FoodRow>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.sheet,
      builder: (_) => FoodSearchSheet(repository: _repo, copy: copy),
    );
    if (food == null || !mounted) return;
    final grams = await _askGrams(copy, initial: 100, name: food.displayName, food: food);
    if (grams == null) return;
    setState(() {
      meal.items.add(PlanItem(
        foodId: food.id,
        name: food.name,
        nameAr: food.nameAr,
        amountG: grams,
        kcal: scaled(food.kcal, grams),
        protein: scaled(food.protein, grams),
        carbs: scaled(food.carbs, grams),
        fat: scaled(food.fat, grams),
      ));
    });
  }

  Future<void> _editAmount(PlanItem item, NutritionCopy copy) async {
    final grams = await _askGrams(copy, initial: item.amountG, name: item.displayName);
    if (grams == null || item.amountG == 0) return;
    setState(() {
      final ratio = grams / item.amountG;
      item.kcal = item.kcal == null ? null : round1(item.kcal! * ratio);
      item.protein = item.protein == null ? null : round1(item.protein! * ratio);
      item.carbs = item.carbs == null ? null : round1(item.carbs! * ratio);
      item.fat = item.fat == null ? null : round1(item.fat! * ratio);
      item.amountG = grams;
    });
  }

  Future<String?> _ask(String label, String initial, {bool multiline = false}) async {
    final controller = TextEditingController(text: initial);
    final copy = NutritionCopy.of(context);
    final value = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surfaceCard,
        title: ScriptText(label, style: AppTypography.title.copyWith(fontSize: 16)),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLines: multiline ? 4 : 1,
          style: AppTypography.bodyText,
          decoration: const InputDecoration(filled: true, fillColor: AppColors.field),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text(copy.cancel)),
          TextButton(onPressed: () => Navigator.pop(context, controller.text), child: Text(copy.save)),
        ],
      ),
    );
    controller.dispose();
    return value;
  }

  Future<double?> _askGrams(
    NutritionCopy copy, {
    required double initial,
    required String name,
    FoodRow? food,
  }) async {
    final controller = TextEditingController(text: initial.round().toString());
    final value = await showDialog<double>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surfaceCard,
        title: ScriptText(name,
            style: AppTypography.title.copyWith(fontSize: 16), maxLines: 2, overflow: TextOverflow.ellipsis),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (food != null)
              Text('${round1(food.kcal)} ${copy.kcal} ${copy.per100}',
                  style: AppTypography.caption.copyWith(color: AppColors.textSecondary)),
            const SizedBox(height: 10),
            TextField(
              controller: controller,
              autofocus: true,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              style: AppTypography.bodyText,
              decoration: InputDecoration(
                labelText: copy.grams,
                filled: true,
                fillColor: AppColors.field,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text(copy.cancel)),
          TextButton(
            onPressed: () {
              final grams = double.tryParse(controller.text.trim().replaceAll(',', '.'));
              Navigator.pop(context, grams != null && grams > 0 ? grams : null);
            },
            child: Text(copy.save),
          ),
        ],
      ),
    );
    controller.dispose();
    return value;
  }

  @override
  Widget build(BuildContext context) {
    final copy = NutritionCopy.of(context);
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 6, 16, 6),
              child: Row(
                children: [
                  const BackChevron(),
                  const SizedBox(width: 6),
                  Expanded(
                    child: ScriptText(copy.title,
                        style: AppTypography.title.copyWith(fontSize: 20), maxLines: 1),
                  ),
                  if (_plan?.isSent == true)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: AppColors.green.withOpacity(0.16),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(copy.sent,
                          style: AppTypography.caption.copyWith(color: AppColors.green)),
                    ),
                ],
              ),
            ),
            Expanded(child: _body(copy)),
            _bottomBar(copy),
          ],
        ),
      ),
    );
  }

  Widget _body(NutritionCopy copy) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator(color: AppColors.red));
    }
    if (_error != null && _plan == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(copy.loadFailed, style: AppTypography.bodyText, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              PrimaryButton(label: copy.retry, expanded: false, height: 42, onPressed: _load),
            ],
          ),
        ),
      );
    }
    final plan = _plan!;
    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 16),
      children: [
        SectionCard(
          title: copy.planTitle,
          child: TextField(
            controller: _title,
            style: AppTypography.bodyText,
            decoration: const InputDecoration(filled: true, fillColor: AppColors.field),
          ),
        ),
        const SizedBox(height: 12),
        SectionCard(
          title: copy.planNote,
          child: TextField(
            controller: _note,
            maxLines: 3,
            style: AppTypography.bodyText,
            decoration: const InputDecoration(filled: true, fillColor: AppColors.field),
          ),
        ),
        const SizedBox(height: 12),
        if (plan.meals.isEmpty) SectionCard(child: Text(copy.empty, style: AppTypography.subtitle)),
        for (final meal in plan.meals) ...[
          _mealCard(plan, meal, copy),
          const SizedBox(height: 12),
        ],
        OutlinedButton.icon(
          onPressed: () => _addMeal(copy),
          icon: const Icon(Icons.add_rounded, size: 18),
          label: Text(copy.addMeal),
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.textPrimary,
            side: const BorderSide(color: AppColors.hairlineStrong),
            padding: const EdgeInsets.symmetric(vertical: 14),
          ),
        ),
      ],
    );
  }

  Widget _mealCard(NutritionPlan plan, PlanMeal meal, NutritionCopy copy) {
    return SectionCard(
      title: meal.name,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            tooltip: copy.mealNote,
            onPressed: () => _editMealNote(meal, copy),
            icon: const Icon(Icons.notes_rounded, size: 18, color: AppColors.textSecondary),
          ),
          IconButton(
            tooltip: copy.remove,
            onPressed: () => setState(() => plan.meals.remove(meal)),
            icon: const Icon(Icons.close_rounded, size: 18, color: AppColors.textDim),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (meal.note.trim().isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: ScriptText(meal.note,
                  style: AppTypography.caption.copyWith(color: AppColors.textSecondary)),
            ),
          if (meal.items.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Text(copy.emptyMeal, style: AppTypography.caption.copyWith(color: AppColors.textDim)),
            ),
          for (final item in meal.items)
            InkWell(
              onTap: () => _editAmount(item, copy),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 7),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ScriptText(item.displayName,
                              style: AppTypography.bodyText.copyWith(fontSize: 13),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis),
                          const SizedBox(height: 2),
                          Text(
                            '${item.amountG.round()} ${copy.gramShort} · '
                            '${round1(item.kcal ?? 0)} ${copy.kcal}',
                            style: AppTypography.caption.copyWith(color: AppColors.textDim),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: copy.remove,
                      onPressed: () => setState(() => meal.items.remove(item)),
                      icon: const Icon(Icons.close_rounded, size: 16, color: AppColors.textDim),
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 4),
          Row(
            children: [
              TextButton.icon(
                onPressed: () => _addFood(meal, copy),
                icon: const Icon(Icons.add_rounded, size: 18, color: AppColors.red),
                label: Text(copy.addFood,
                    style: AppTypography.label.copyWith(color: AppColors.red, fontSize: 12)),
              ),
              const Spacer(),
              Text('${round1(meal.kcal)} ${copy.kcal}',
                  style: AppTypography.label.copyWith(fontSize: 12, color: AppColors.textSecondary)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _bottomBar(NutritionCopy copy) {
    final plan = _plan;
    if (plan == null) return const SizedBox.shrink();
    return Container(
      padding: EdgeInsets.fromLTRB(16, 12, 16, 12 + MediaQuery.of(context).padding.bottom),
      decoration: const BoxDecoration(
        color: AppColors.navBackground,
        border: Border(top: BorderSide(color: AppColors.hairline)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${round1(plan.kcal)} ${copy.kcal}',
                        style: AppTypography.title.copyWith(fontSize: 18)),
                    const SizedBox(height: 2),
                    Text(
                      '${copy.protein} ${round1(plan.protein)} · ${copy.carbs} ${round1(plan.carbs)} · ${copy.fat} ${round1(plan.fat)}',
                      style: AppTypography.caption.copyWith(color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: _busy ? null : () => _commit(send: false),
                child: Text(copy.save,
                    style: AppTypography.label.copyWith(color: AppColors.textSecondary)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          PrimaryButton(
            label: _busy ? copy.saving : (plan.isSent ? copy.resend : copy.send),
            onPressed: _busy ? null : () => _commit(send: true),
          ),
          if (_flash != null) ...[
            const SizedBox(height: 6),
            Text(_flash!, style: AppTypography.caption.copyWith(color: AppColors.green)),
          ],
        ],
      ),
    );
  }
}

/// The catalogue search, on the same endpoint and the same rows the client app
/// reads, so a food means one thing in both apps.
class FoodSearchSheet extends StatefulWidget {
  const FoodSearchSheet({super.key, required this.repository, required this.copy});

  final ApiNutritionRepository repository;
  final NutritionCopy copy;

  @override
  State<FoodSearchSheet> createState() => _FoodSearchSheetState();
}

class _FoodSearchSheetState extends State<FoodSearchSheet> {
  final _controller = TextEditingController();
  Timer? _debounce;
  List<FoodRow> _rows = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _search('');
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () => _search(value));
  }

  Future<void> _search(String query) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final rows = await widget.repository.searchFoods(query);
      if (!mounted) return;
      setState(() {
        _rows = rows;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        // His words, not the exception's: a stack trace on screen is not a
        // message, and the retry beside it is the action that fixes it.
        _error = NutritionCopy.of(context).loadFailed;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final copy = widget.copy;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.72,
        child: Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.hairlineStrong,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: TextField(
                controller: _controller,
                autofocus: true,
                onChanged: _onChanged,
                style: AppTypography.bodyText,
                decoration: InputDecoration(
                  hintText: copy.searchFood,
                  filled: true,
                  fillColor: AppColors.field,
                  prefixIcon: const Icon(Icons.search_rounded, size: 20, color: AppColors.textDim),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
            Expanded(child: _list(copy)),
          ],
        ),
      ),
    );
  }

  Widget _list(NutritionCopy copy) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator(color: AppColors.red));
    }
    if (_error != null) {
      return Center(
        child: TextButton(
          onPressed: () => _search(_controller.text),
          child: Text(copy.retry, style: AppTypography.label.copyWith(color: AppColors.red)),
        ),
      );
    }
    if (_rows.isEmpty) {
      return Center(child: Text(copy.noFoods, style: AppTypography.subtitle));
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
      itemCount: _rows.length,
      separatorBuilder: (_, __) => const Divider(color: AppColors.divider, height: 1),
      itemBuilder: (context, index) {
        final food = _rows[index];
        return ListTile(
          contentPadding: EdgeInsets.zero,
          title: ScriptText(food.displayName,
              style: AppTypography.bodyText.copyWith(fontSize: 14), maxLines: 2),
          subtitle: Text(
            '${_NutritionPlanScreenState.round1(food.kcal)} ${copy.kcal} ${copy.per100}',
            style: AppTypography.caption.copyWith(color: AppColors.textDim),
          ),
          onTap: () => Navigator.pop(context, food),
        );
      },
    );
  }
}
