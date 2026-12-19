import 'dart:async';

import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';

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
import 'food_category.dart';
import 'nutrition_plan.dart';

/// The words this screen adds. Kept beside the screen rather than in the arb
/// files so the plan feature lands whole; both languages are here, so an English
/// build does not show Arabic.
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
            NutritionPlan(title: '${widget.clientName} — ${AppLocalizations.of(context).nutTitle}');
        _title.text = _plan!.title;
        _note.text = _plan!.note;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        // His words, not the exception's: a stack trace on screen is not a
        // message, and the retry beside it is the action that fixes it.
        _error = AppLocalizations.of(context).nutLoadFailed;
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
    final l = AppLocalizations.of(context);
    try {
      plan.title = _title.text.trim().isEmpty ? plan.title : _title.text.trim();
      plan.note = _note.text.trim();
      plan.id ??= await _repo.create(clientId: widget.clientId, title: plan.title);
      final saved = await _repo.save(plan);
      if (send) await _repo.send(saved.id!);
      if (!mounted) return;
      setState(() {
        if (send) plan.status = 'sent';
        _flash = send ? l.nutSentNow : l.nutSavedDraft;
        _busy = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        // His words, not the exception's: a stack trace on screen is not a
        // message, and the retry beside it is the action that fixes it.
        _error = AppLocalizations.of(context).nutLoadFailed;
        _busy = false;
      });
    }
  }

  Future<void> _addMeal(AppLocalizations l) async {
    final name = await _ask(l.nutMealName, '');
    if (name == null || name.trim().isEmpty) return;
    setState(() => _plan!.meals.add(PlanMeal(name: name.trim())));
  }

  Future<void> _editMealNote(PlanMeal meal, AppLocalizations l) async {
    final note = await _ask(l.nutMealNote, meal.note, multiline: true);
    if (note == null) return;
    setState(() => meal.note = note.trim());
  }

  Future<void> _addFood(PlanMeal meal, AppLocalizations l) async {
    final food = await showModalBottomSheet<FoodRow>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.sheet,
      builder: (_) => FoodSearchSheet(repository: _repo, l: l),
    );
    if (food == null || !mounted) return;
    final grams = await _askGrams(l, initial: 100, name: food.displayName, food: food);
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

  Future<void> _editAmount(PlanItem item, AppLocalizations l) async {
    final grams = await _askGrams(l, initial: item.amountG, name: item.displayName);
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
    final l = AppLocalizations.of(context);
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
          TextButton(onPressed: () => Navigator.pop(context), child: Text(l.nutCancel)),
          TextButton(onPressed: () => Navigator.pop(context, controller.text), child: Text(l.nutSave)),
        ],
      ),
    );
    controller.dispose();
    return value;
  }

  Future<double?> _askGrams(
    AppLocalizations l, {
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
              Text('${round1(food.kcal)} ${l.nutKcal} ${l.nutPer100}',
                  style: AppTypography.caption.copyWith(color: AppColors.textSecondary)),
            const SizedBox(height: 10),
            TextField(
              controller: controller,
              autofocus: true,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              style: AppTypography.bodyText,
              decoration: InputDecoration(
                labelText: l.nutGrams,
                filled: true,
                fillColor: AppColors.field,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text(l.nutCancel)),
          TextButton(
            onPressed: () {
              final grams = double.tryParse(controller.text.trim().replaceAll(',', '.'));
              Navigator.pop(context, grams != null && grams > 0 ? grams : null);
            },
            child: Text(l.nutSave),
          ),
        ],
      ),
    );
    controller.dispose();
    return value;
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
                  const BackChevron(),
                  const SizedBox(width: 6),
                  Expanded(
                    child: ScriptText(l.nutTitle,
                        style: AppTypography.title.copyWith(fontSize: 20), maxLines: 1),
                  ),
                  if (_plan?.isSent == true)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: AppColors.green.withOpacity(0.16),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(l.nutSent,
                          style: AppTypography.caption.copyWith(color: AppColors.green)),
                    ),
                ],
              ),
            ),
            Expanded(child: _body(l)),
            _bottomBar(l),
          ],
        ),
      ),
    );
  }

  Widget _body(AppLocalizations l) {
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
              Text(l.nutLoadFailed, style: AppTypography.bodyText, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              PrimaryButton(label: l.nutRetry, expanded: false, height: 42, onPressed: _load),
            ],
          ),
        ),
      );
    }
    final plan = _plan!;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 18),
      children: [
        _totalCard(plan, l),
        const SizedBox(height: 12),
        SectionCard(
          title: l.nutPlanTitle,
          child: TextField(
            controller: _title,
            style: AppTypography.bodyText,
            decoration: const InputDecoration(filled: true, fillColor: AppColors.field),
          ),
        ),
        const SizedBox(height: 10),
        SectionCard(
          title: l.nutPlanNote,
          child: TextField(
            controller: _note,
            maxLines: 2,
            style: AppTypography.bodyText,
            decoration: const InputDecoration(filled: true, fillColor: AppColors.field),
          ),
        ),
        const SizedBox(height: 14),
        if (plan.meals.isEmpty)
          SectionCard(child: Text(l.nutEmpty, style: AppTypography.subtitle)),
        for (final meal in plan.meals) ...[
          _mealCard(plan, meal, l),
          const SizedBox(height: 10),
        ],
        const SizedBox(height: 2),
        OutlinedButton.icon(
          onPressed: () => _addMeal(l),
          icon: const Icon(Icons.add_rounded, size: 18),
          label: Text(l.nutAddMeal),
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.textPrimary,
            side: const BorderSide(color: AppColors.hairlineStrong),
            padding: const EdgeInsets.symmetric(vertical: 14),
          ),
        ),
      ],
    );
  }

  /// The day at a glance: the calories the meals add up to, and what part of
  /// them comes from each macro. The bar is the three shares of the total, not
  /// a target: the catalogue gives numbers, not a goal.
  Widget _totalCard(NutritionPlan plan, AppLocalizations l) {
    final proteinKcal = plan.protein * 4;
    final carbsKcal = plan.carbs * 4;
    final fatKcal = plan.fat * 9;
    final macroTotal = proteinKcal + carbsKcal + fatKcal;
    double share(double part) => macroTotal <= 0 ? 0 : part / macroTotal;

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l.nutToday,
                        style: AppTypography.caption.copyWith(
                            fontSize: 9, letterSpacing: .6, color: AppColors.textDim)),
                    const SizedBox(height: 3),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text('${round1(plan.kcal)}',
                            style: AppTypography.title.copyWith(fontSize: 26, height: 1.05)),
                        const SizedBox(width: 4),
                        Text(l.nutKcal,
                            style: AppTypography.caption
                                .copyWith(fontSize: 11, color: AppColors.textSecondary)),
                      ],
                    ),
                  ],
                ),
              ),
              Text(
                '${l.nutProtein} ${round1(plan.protein)} · ${l.nutCarbs} ${round1(plan.carbs)} · '
                '${l.nutFat} ${round1(plan.fat)} ${l.nutGramShort}',
                style: AppTypography.caption.copyWith(fontSize: 9.5, color: AppColors.textMuted),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: Row(
              children: [
                Expanded(flex: (share(proteinKcal) * 1000).round().clamp(0, 1000), child: _bar(AppColors.red)),
                Expanded(flex: (share(carbsKcal) * 1000).round().clamp(0, 1000), child: _bar(const Color(0xFF7A0C11))),
                Expanded(flex: (share(fatKcal) * 1000).round().clamp(0, 1000), child: _bar(const Color(0xFF3A3A3D))),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(child: Text('${l.nutProtein} ${round1(proteinKcal)}', style: _barLabel())),
              Expanded(
                child: Text('${l.nutCarbs} ${round1(carbsKcal)}',
                    textAlign: TextAlign.center, style: _barLabel()),
              ),
              Expanded(
                child: Text('${l.nutFat} ${round1(fatKcal)}',
                    textAlign: TextAlign.end, style: _barLabel()),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _bar(Color color) => Container(height: 7, color: color);

  TextStyle _barLabel() =>
      AppTypography.caption.copyWith(fontSize: 9.5, color: AppColors.textDim);

  Widget _mealCard(NutritionPlan plan, PlanMeal meal, AppLocalizations l) {
    final active = meal.items.isNotEmpty;
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 11, 12, 8),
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
              Expanded(
                child: ScriptText(meal.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.title.copyWith(fontSize: 12.5)),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: active ? const Color(0x22E6171F) : AppColors.surfaceAlt,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: active ? const Color(0x4DE6171F) : AppColors.hairline),
                ),
                child: Text(
                  '${round1(meal.kcal)} ${l.nutKcal}',
                  style: AppTypography.caption.copyWith(
                    fontSize: 9,
                    color: active ? const Color(0xFFFF5A60) : AppColors.textMuted,
                  ),
                ),
              ),
              IconButton(
                tooltip: l.nutRemove,
                visualDensity: VisualDensity.compact,
                onPressed: () => setState(() => plan.meals.remove(meal)),
                icon: const Icon(Icons.close_rounded, size: 15, color: AppColors.textDim),
              ),
            ],
          ),
          GestureDetector(
            onTap: () => _editMealNote(meal, l),
            behavior: HitTestBehavior.opaque,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: ScriptText(
                meal.note.trim().isEmpty ? l.nutMealNote : meal.note,
                style: AppTypography.caption.copyWith(
                  fontSize: 10.5,
                  color: meal.note.trim().isEmpty ? AppColors.textDim : AppColors.textSecondary,
                ),
              ),
            ),
          ),
          if (meal.items.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Text(l.nutEmptyMeal,
                  style: AppTypography.caption.copyWith(fontSize: 11, color: AppColors.textDim)),
            ),
          for (final item in meal.items)
            InkWell(
              onTap: () => _editAmount(item, l),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ScriptText(item.displayName,
                              style: AppTypography.caption.copyWith(fontSize: 11.5),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis),
                          const SizedBox(height: 2),
                          Text(
                            '${item.amountG.round()} ${l.nutGramShort} · '
                            '${l.nutProtein} ${round1(item.protein ?? 0)} · '
                            '${l.nutCarbs} ${round1(item.carbs ?? 0)} · '
                            '${l.nutFat} ${round1(item.fat ?? 0)}',
                            style: AppTypography.caption
                                .copyWith(fontSize: 9, color: AppColors.textDim),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text('${round1(item.kcal ?? 0)}',
                        style: AppTypography.caption.copyWith(fontSize: 11, fontWeight: FontWeight.w600)),
                    IconButton(
                      tooltip: l.nutRemove,
                      visualDensity: VisualDensity.compact,
                      onPressed: () => setState(() => meal.items.remove(item)),
                      icon: const Icon(Icons.close_rounded, size: 14, color: AppColors.textDim),
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 2),
          InkWell(
            onTap: () => _addFood(meal, l),
            child: Container(
              height: 32,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(9),
                border: Border.all(color: AppColors.hairline),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.add_rounded, size: 14, color: AppColors.textSecondary),
                  const SizedBox(width: 4),
                  Text(l.nutAddFood,
                      style: AppTypography.caption.copyWith(fontSize: 10.5, color: AppColors.textSecondary)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _bottomBar(AppLocalizations l) {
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
                    Text('${round1(plan.kcal)} ${l.nutKcal}',
                        style: AppTypography.title.copyWith(fontSize: 18)),
                    const SizedBox(height: 2),
                    Text(
                      '${l.nutProtein} ${round1(plan.protein)} ${l.nutGramShort} · '
                      '${l.nutCarbs} ${round1(plan.carbs)} ${l.nutGramShort} · '
                      '${l.nutFat} ${round1(plan.fat)} ${l.nutGramShort}',
                      style: AppTypography.caption.copyWith(color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: _busy ? null : () => _commit(send: false),
                child: Text(l.nutSave,
                    style: AppTypography.label.copyWith(color: AppColors.textSecondary)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          PrimaryButton(
            label: _busy ? l.nutSaving : (plan.isSent ? l.nutResend : l.nutSend),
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
  const FoodSearchSheet({super.key, required this.repository, required this.l});

  final ApiNutritionRepository repository;
  final AppLocalizations l;

  @override
  State<FoodSearchSheet> createState() => _FoodSearchSheetState();
}

class _FoodSearchSheetState extends State<FoodSearchSheet> {
  final _controller = TextEditingController();
  Timer? _debounce;
  List<FoodRow> _rows = const [];
  bool _loading = true;
  String? _error;
  String _shelf = 'all';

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
      // A shelf with nothing typed asks the server for that shelf's own word,
      // then holds the answer to the shelf: the rows on screen are the shelf,
      // not the first page of the whole catalogue filtered down to two.
      final shelf = FoodCategory.byId(_shelf);
      final typed = query.trim();
      final ask = typed.isEmpty && shelf.seed.isNotEmpty ? shelf.seed : typed;
      final rows = await widget.repository.searchFoods(ask);
      final kept = _shelf == 'all'
          ? rows
          : rows.where((row) => FoodCategory.shelfOf(row.name) == _shelf).toList(growable: false);
      if (!mounted) return;
      setState(() {
        _rows = kept;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        // His words, not the exception's: a stack trace on screen is not a
        // message, and the retry beside it is the action that fixes it.
        _error = AppLocalizations.of(context).nutLoadFailed;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = widget.l;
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
                  hintText: l.nutSearchFood,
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
            _shelves(l),
            Expanded(child: _list(l)),
          ],
        ),
      ),
    );
  }

  /// The shelves the coach picks from. The catalogue has no category column,
  /// so a shelf is read from the food's name (see [FoodCategory]).
  Widget _shelves(AppLocalizations l) {
    return SizedBox(
      height: 34,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: [
          _shelfChip(l.foodCatAll, 'all'),
          for (final shelf in FoodCategory.shelves) _shelfChip(shelf.label(l), shelf.id),
        ],
      ),
    );
  }

  Widget _shelfChip(String label, String id) {
    final picked = _shelf == id;
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 6),
      child: GestureDetector(
        onTap: () {
          setState(() => _shelf = id);
          _search(_controller.text);
        },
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

  Widget _list(AppLocalizations l) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator(color: AppColors.red));
    }
    if (_error != null) {
      return Center(
        child: TextButton(
          onPressed: () => _search(_controller.text),
          child: Text(l.nutRetry, style: AppTypography.label.copyWith(color: AppColors.red)),
        ),
      );
    }
    if (_rows.isEmpty) {
      return Center(child: Text(l.nutNoFoods, style: AppTypography.subtitle));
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
            '${_NutritionPlanScreenState.round1(food.kcal)} ${l.nutKcal} ${l.nutPer100}',
            style: AppTypography.caption.copyWith(color: AppColors.textDim),
          ),
          onTap: () => Navigator.pop(context, food),
        );
      },
    );
  }
}
