import 'dart:async';

import 'package:flutter/material.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/screen_header.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../domain/entities/food_hit.dart';
import '../../domain/entities/meal_entry.dart';
import '../../domain/food_category.dart';

/// Adding something he ate, from the club's own food catalogue.
///
/// This is the screen a client with no coach gets: he searches the real
/// catalogue (per 100 g numbers straight from the server), picks a food, says how
/// many grams, and the entry is logged with the numbers that weight works out to.
/// There is no blank "type your calories" box, because a number nobody can check
/// is not a meal.
class FoodSearchScreen extends StatefulWidget {
  const FoodSearchScreen({
    super.key,
    this.search,
    this.onLog,
    this.initialSlot = MealSlot.lunch,
  });

  /// Null with no backend: the screen then says so instead of pretending.
  final Future<List<FoodHit>> Function(String query)? search;
  final Future<void> Function(FoodHit food, double grams, MealSlot slot)? onLog;
  final MealSlot initialSlot;

  @override
  State<FoodSearchScreen> createState() => _FoodSearchScreenState();
}

class _FoodSearchScreenState extends State<FoodSearchScreen> {
  final TextEditingController _query = TextEditingController();
  Timer? _debounce;
  List<FoodHit> _hits = const [];
  bool _busy = false;
  bool _searched = false;
  String? _problem;
  late MealSlot _slot = widget.initialSlot;

  @override
  void dispose() {
    _debounce?.cancel();
    _query.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    _debounce?.cancel();
    if (value.trim().length < 2) {
      setState(() {
        _hits = const [];
        _searched = false;
        _problem = null;
      });
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 350), () => _run(value));
  }

  Future<void> _run(String value) async {
    final search = widget.search;
    if (search == null) return;
    setState(() {
      _busy = true;
      _problem = null;
    });
    try {
      final hits = await search(value);
      if (!mounted) return;
      setState(() {
        _hits = hits;
        _busy = false;
        _searched = true;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _searched = true;
        _problem = AppLocalizations.of(context).foodSearchFailed;
      });
    }
  }

  Future<void> _pick(FoodHit food) async {
    final grams = await showModalBottomSheet<double>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      builder: (_) => _GramsSheet(
          food: food,
          initialSlot: _slot,
          slot: _slot,
          onSlot: (s) => setState(() => _slot = s)),
    );
    if (grams == null || grams <= 0) return;
    final log = widget.onLog;
    if (log == null) return;
    try {
      await log(food, grams, _slot);
      if (mounted) unawaited(Navigator.of(context).maybePop(true));
    } catch (_) {
      if (!mounted) return;
      setState(() => _problem = AppLocalizations.of(context).foodLogFailed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final arabic = Localizations.localeOf(context).languageCode == 'ar';
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
              child: Row(
                children: [
                  BackChevron(onTap: () => Navigator.of(context).maybePop()),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(t.foodSearchTitle,
                        style: AppTypography.screenTitleFor(
                                Directionality.of(context))
                            .copyWith(fontSize: 20)),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: TextField(
                controller: _query,
                onChanged: _onChanged,
                autofocus: true,
                style: AppTypography.subtitle.copyWith(fontSize: 14),
                decoration: InputDecoration(
                  hintText: t.foodSearchHint,
                  hintStyle: AppTypography.caption.copyWith(fontSize: 12.5),
                  prefixIcon: const Icon(Icons.search_rounded,
                      size: 20, color: AppColors.textDim),
                ),
              ),
            ),
            if (_busy)
              const LinearProgressIndicator(minHeight: 2, color: AppColors.red),
            Expanded(
              child: _hits.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(28),
                        child: Text(
                          _problem ??
                              (_searched
                                  ? t.foodSearchEmpty
                                  : t.foodSearchPrompt),
                          textAlign: TextAlign.center,
                          style: AppTypography.subtitle.copyWith(
                              fontSize: 13,
                              height: 1.5,
                              color: AppColors.textDim),
                        ),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
                      itemCount: _hits.length,
                      separatorBuilder: (_, __) =>
                          const Divider(height: 1, color: AppColors.hairline),
                      itemBuilder: (context, i) =>
                          _row(context, t, _hits[i], arabic),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  /// The picture beside a food, from what the food is.
  ///
  /// The catalogue carries no image and no category (name and numbers only), so
  /// the kind is read from the name and drawn as a symbol in its own colour: a
  /// chicken reads as chicken, rice as rice, and anything unrecognised as a plain
  /// plate rather than as a wrong picture.
  Widget _categoryTile(FoodHit food) {
    final category = categoryOf(food.name, nameAr: food.nameAr);
    final (icon, color) = switch (category) {
      // A grill for the bird, not the tapas plate: the plate's two cups read as
      // drinks beside a chicken row.
      FoodCategory.chicken => (
          Icons.outdoor_grill_rounded,
          const Color(0xFFD9A15B)
        ),
      FoodCategory.meat => (
          Icons.kebab_dining_rounded,
          const Color(0xFFC0574F)
        ),
      FoodCategory.fish => (Icons.set_meal_rounded, const Color(0xFF4C8FD1)),
      FoodCategory.rice => (Icons.rice_bowl_rounded, const Color(0xFFCFC08A)),
      FoodCategory.pasta => (
          Icons.dinner_dining_rounded,
          const Color(0xFFD8B26A)
        ),
      FoodCategory.bread => (
          Icons.bakery_dining_rounded,
          const Color(0xFFC99A63)
        ),
      FoodCategory.egg => (Icons.egg_rounded, const Color(0xFFE0C86A)),
      FoodCategory.dairy => (
          Icons.local_drink_rounded,
          const Color(0xFFB9C6D6)
        ),
      FoodCategory.fruit => (Icons.apple, const Color(0xFFCE6B6B)),
      FoodCategory.vegetable => (Icons.eco_rounded, const Color(0xFF5FAF72)),
      FoodCategory.nuts => (Icons.spa_rounded, const Color(0xFFB08A5A)),
      FoodCategory.oil => (Icons.water_drop_rounded, const Color(0xFFD2B24C)),
      FoodCategory.sweets => (Icons.cake_rounded, const Color(0xFFD98BB0)),
      FoodCategory.drink => (Icons.local_cafe_rounded, const Color(0xFF8AB6C9)),
      FoodCategory.other => (Icons.restaurant_rounded, const Color(0xFF9AA0A6)),
    };
    return Container(
      width: 46,
      height: 46,
      decoration: BoxDecoration(
        color: color.withOpacity(0.16),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.35)),
      ),
      child: Icon(icon, size: 24, color: color),
    );
  }

  /// How many rows in this answer carry the same name. Two rows that read the
  /// same leave him guessing, so a repeated name gets the English row under it.
  int _sameName(FoodHit food, bool arabic) {
    final mine = food.label(arabic: arabic).trim();
    return _hits.where((h) => h.label(arabic: arabic).trim() == mine).length;
  }

  Widget _row(
      BuildContext context, AppLocalizations t, FoodHit food, bool arabic) {
    return InkWell(
      onTap: () => _pick(food),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            _categoryTile(food),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ScriptText(food.label(arabic: arabic),
                      style: AppTypography.title
                          .copyWith(fontSize: 14, height: 1.25)),
                  // Only when the name repeats: the row's own English words are
                  // what tells the two apart, and nothing else does.
                  if (arabic && _sameName(food, arabic) > 1) ...[
                    const SizedBox(height: 2),
                    Text(food.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.caption.copyWith(
                            fontSize: 10.5, color: AppColors.textDim)),
                  ],
                  const SizedBox(height: 3),
                  Text(
                    '${t.foodPer100(food.kcalPer100.round())} · '
                    '${t.foodMacros(food.proteinPer100.round(), food.carbsPer100.round(), food.fatPer100.round())}',
                    style: AppTypography.caption
                        .copyWith(fontSize: 11.5, color: AppColors.textDim),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            const Icon(Icons.add_circle_outline_rounded,
                size: 22, color: AppColors.red),
          ],
        ),
      ),
    );
  }
}

/// How much of it: the grams, the slot, and the numbers that weight works out
/// to before he commits to them.
class _GramsSheet extends StatefulWidget {
  const _GramsSheet({
    required this.food,
    required this.initialSlot,
    required this.slot,
    required this.onSlot,
  });

  final FoodHit food;
  final MealSlot initialSlot;
  final MealSlot slot;
  final void Function(MealSlot slot) onSlot;

  @override
  State<_GramsSheet> createState() => _GramsSheetState();
}

class _GramsSheetState extends State<_GramsSheet> {
  String _slotName(AppLocalizations t, MealSlot slot) => switch (slot) {
        MealSlot.breakfast => t.slotBreakfast,
        MealSlot.lunch => t.slotLunch,
        MealSlot.dinner => t.slotDinner,
        MealSlot.snack => t.slotSnack,
      };

  final TextEditingController _grams = TextEditingController(text: '100');
  late MealSlot _slot = widget.slot;

  @override
  void dispose() {
    _grams.dispose();
    super.dispose();
  }

  double get _amount {
    final value = double.tryParse(_grams.text.trim().replaceAll(',', '.'));
    return value == null || value <= 0 ? 0 : value;
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final f = widget.food;
    final factor = _amount / 100;
    final kcal = f.kcalPer100 * factor;
    return Padding(
      padding: EdgeInsets.fromLTRB(
          16, 18, 16, 16 + MediaQuery.of(context).viewInsets.bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
              f.label(
                  arabic: Localizations.localeOf(context).languageCode == 'ar'),
              style: AppTypography.title.copyWith(fontSize: 16)),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _grams,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  onChanged: (_) => setState(() {}),
                  style: AppTypography.subtitle.copyWith(fontSize: 15),
                  decoration: InputDecoration(labelText: t.foodGrams),
                ),
              ),
              const SizedBox(width: 12),
              Text(t.kcalValue('${kcal.round()}'),
                  style: AppTypography.title
                      .copyWith(fontSize: 16, color: AppColors.red)),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            children: [
              for (final slot in MealSlot.values)
                ChoiceChip(
                  selected: _slot == slot,
                  label: Text(_slotName(t, slot),
                      style: AppTypography.caption.copyWith(fontSize: 12)),
                  onSelected: (_) => setState(() => _slot = slot),
                ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _amount <= 0
                  ? null
                  : () => Navigator.of(context).pop(_amount),
              child: Text(t.foodAddToDay,
                  style: AppTypography.label.copyWith(fontSize: 14)),
            ),
          ),
        ],
      ),
    );
  }
}
