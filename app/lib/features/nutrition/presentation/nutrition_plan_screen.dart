import 'package:flutter/material.dart';

import '../../../core/ui/theme/app_colors.dart';
import '../../../core/ui/theme/app_typography.dart';
import '../../../core/ui/widgets/primary_button.dart';
import '../../../core/ui/widgets/screen_header.dart';
import '../../../core/ui/widgets/script_text.dart';
import '../data/api_nutrition_repository.dart';
import 'food_pick.dart';
import '../domain/nutrition_plan.dart';

/// The words this screen adds, in both languages, so neither build shows the
/// other's.
class PlanCopy {
  const PlanCopy(this.ar);
  final bool ar;

  String get title => ar ? 'خطة الأكل' : 'Your nutrition plan';
  String get today => ar ? 'النهاردة' : 'Today';
  String get eaten => ar ? 'اتاكلت' : 'Eaten';
  String get markEaten => ar ? 'علّم إنك أكلتها' : 'Mark as eaten';
  String get undo => ar ? 'ارجّع' : 'Undo';
  String get kcal => ar ? 'سعرة' : 'kcal';
  String get protein => ar ? 'بروتين' : 'protein';
  String get carbs => ar ? 'كارب' : 'carbs';
  String get fat => ar ? 'دهون' : 'fat';
  String get grams => ar ? 'جم' : 'g';
  String get noPlan => ar
      ? 'مفيش خطة أكل من الكوتش لسه. لما يبعتهالك هتلاقيها هنا.'
      : 'Your coach has not sent a nutrition plan yet. It lands here when he does.';
  String get failed => ar ? 'مقدرتش أجيب الخطة' : 'The plan could not be read';
  String get retry => ar ? 'حاول تاني' : 'Try again';
  String get fromCoach => ar ? 'من الكوتش' : 'From your coach';
  String get dayTotal => ar ? 'إجمالي اليوم' : 'Day total';
  String get eatenOf => ar ? 'وجبات اتاكلت' : 'meals eaten';
  String get noFoods =>
      ar ? 'مفيش أكل مسجل في الوجبة دي' : 'No foods listed in this meal';
  String get swap => ar ? 'بدّل' : 'Swap';
  String get swapMeal => ar ? 'بدّل الوجبة' : 'Swap the meal';
  String get swapDone => ar ? 'اتغيّرت' : 'Swapped';
  String get swapFailed => ar ? 'مقدرتش أستبدلها' : 'The swap did not go through';

  static PlanCopy of(BuildContext context) =>
      PlanCopy(Localizations.localeOf(context).languageCode == 'ar');
}

/// The plan the coach sent, meal by meal, with the day's totals and a tick on
/// each meal he has eaten today.
///
/// Read-only by design: the plan belongs to the coach, and the only thing the
/// client writes is his own tick, which is one row per meal per day.
class NutritionPlanScreen extends StatefulWidget {
  const NutritionPlanScreen({
    super.key,
    required this.repository,
    this.pickReplacement,
  });

  final ApiNutritionRepository repository;

  /// Asks him for a catalogue food and a weight, then hands back what he chose.
  /// Null where there is no catalogue to ask (a golden, or no backend), and the
  /// swap buttons are not drawn at all.
  final Future<FoodPick?> Function()? pickReplacement;

  @override
  State<NutritionPlanScreen> createState() => _NutritionPlanScreenState();
}

class _NutritionPlanScreenState extends State<NutritionPlanScreen> {
  NutritionPlan? _plan;
  bool _loading = true;
  bool _failed = false;
  String? _busyMealId;
  String? _busyItemId;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _failed = false;
    });
    try {
      final plan = await widget.repository.plan();
      if (!mounted) return;
      setState(() {
        _plan = plan;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _failed = true;
        _loading = false;
      });
    }
  }

  Future<void> _toggle(PlanMeal meal, bool eaten) async {
    if (_busyMealId != null) return;
    setState(() => _busyMealId = meal.id);
    try {
      await widget.repository.setEaten(meal.id, eaten: eaten);
      if (!mounted) return;
      // The tick is a fact on the server; read the plan back rather than
      // guessing what the totals now say.
      final plan = await widget.repository.plan();
      if (!mounted) return;
      setState(() {
        _plan = plan;
        _busyMealId = null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _busyMealId = null);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(PlanCopy.of(context).failed)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final copy = PlanCopy.of(context);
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
                        style: AppTypography.title.copyWith(fontSize: 20),
                        maxLines: 1),
                  ),
                ],
              ),
            ),
            Expanded(child: _body(copy)),
          ],
        ),
      ),
    );
  }

  Widget _body(PlanCopy copy) {
    if (_loading) {
      return const Center(
          child: CircularProgressIndicator(color: AppColors.red));
    }
    if (_failed) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(copy.failed,
                  style: AppTypography.bodyText, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              PrimaryButton(
                  label: copy.retry,
                  expanded: false,
                  height: 42,
                  onPressed: _load),
            ],
          ),
        ),
      );
    }
    final plan = _plan;
    if (plan == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Text(copy.noPlan,
              style: AppTypography.subtitle.copyWith(height: 1.6),
              textAlign: TextAlign.center),
        ),
      );
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        Text(plan.title,
            style: AppTypography.screenTitleUpright.copyWith(fontSize: 24)),
        if (plan.coachName != null) ...[
          const SizedBox(height: 6),
          Text('${copy.fromCoach} ${plan.coachName}',
              style: AppTypography.caption.copyWith(color: AppColors.textDim)),
        ],
        const SizedBox(height: 16),
        _totalsCard(plan, copy),
        if (plan.note.trim().isNotEmpty) ...[
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.hairline),
            ),
            child: ScriptText(plan.note,
                style:
                    AppTypography.subtitle.copyWith(fontSize: 13, height: 1.5)),
          ),
        ],
        const SizedBox(height: 18),
        for (final meal in plan.meals) ...[
          _mealCard(meal, copy),
          const SizedBox(height: 12),
        ],
      ],
    );
  }

  Widget _totalsCard(NutritionPlan plan, PlanCopy copy) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
          colors: [Color(0xFF1B0C0E), AppColors.surface],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(copy.dayTotal,
              style: AppTypography.caption.copyWith(color: AppColors.textDim)),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text('${plan.kcal.round()}',
                  style: AppTypography.heroTitle.copyWith(fontSize: 32)),
              const SizedBox(width: 6),
              Text(copy.kcal,
                  style: AppTypography.caption
                      .copyWith(color: AppColors.textSecondary)),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '${copy.protein} ${plan.protein.round()} · ${copy.carbs} ${plan.carbs.round()} · ${copy.fat} ${plan.fat.round()}',
            style:
                AppTypography.caption.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 10),
          Text('${plan.eatenCount} / ${plan.meals.length} ${copy.eatenOf}',
              style: AppTypography.caption.copyWith(color: AppColors.textDim)),
        ],
      ),
    );
  }

  /// One item replaced, then the whole plan redrawn from the server's answer:
  /// the calories are the server's arithmetic, not the screen's.
  Future<void> _swapItem(PlanFood food) async {
    final pick = widget.pickReplacement;
    if (pick == null || food.id == null || _busyItemId != null) return;
    final chosen = await pick();
    if (chosen == null || !mounted) return;
    setState(() => _busyItemId = food.id);
    try {
      final plan =
          await widget.repository.swapItem(food.id!, chosen.foodId, chosen.grams);
      if (!mounted) return;
      setState(() {
        if (plan != null) _plan = plan;
        _busyItemId = null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _busyItemId = null);
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(PlanCopy.of(context).swapFailed)));
    }
  }

  /// A whole meal replaced with one food: the coach's items are set aside on
  /// the server, never deleted.
  Future<void> _swapMeal(PlanMeal meal) async {
    final pick = widget.pickReplacement;
    if (pick == null || _busyMealId != null) return;
    final chosen = await pick();
    if (chosen == null || !mounted) return;
    setState(() => _busyMealId = meal.id);
    try {
      final plan =
          await widget.repository.swapMeal(meal.id, chosen.foodId, chosen.grams);
      if (!mounted) return;
      setState(() {
        if (plan != null) _plan = plan;
        _busyMealId = null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _busyMealId = null);
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(PlanCopy.of(context).swapFailed)));
    }
  }

  Widget _mealCard(PlanMeal meal, PlanCopy copy) {
    final busy = _busyMealId == meal.id;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 13, 14, 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: meal.eatenToday
              ? AppColors.green.withOpacity(0.45)
              : AppColors.hairline,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: ScriptText(meal.name,
                    style: AppTypography.title.copyWith(fontSize: 16),
                    maxLines: 1),
              ),
              const SizedBox(width: 10),
              Text('${meal.kcal.round()} ${copy.kcal}',
                  style: AppTypography.caption
                      .copyWith(color: AppColors.textSecondary)),
            ],
          ),
          if (meal.note.trim().isNotEmpty) ...[
            const SizedBox(height: 6),
            ScriptText(meal.note,
                style: AppTypography.caption
                    .copyWith(color: AppColors.textDim, height: 1.5)),
          ],
          const SizedBox(height: 10),
          if (meal.foods.isEmpty)
            Text(copy.noFoods,
                style:
                    AppTypography.caption.copyWith(color: AppColors.textDim)),
          for (final food in meal.foods)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(
                children: [
                  Expanded(
                    child: ScriptText(food.displayName,
                        style: AppTypography.bodyText.copyWith(fontSize: 13),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis),
                  ),
                  const SizedBox(width: 10),
                  Text('${food.amountG.round()} ${copy.grams}',
                      style: AppTypography.caption
                          .copyWith(color: AppColors.textSecondary)),
                  const SizedBox(width: 10),
                  SizedBox(
                    width: 58,
                    child: Text('${(food.kcal ?? 0).round()} ${copy.kcal}',
                        textAlign: TextAlign.end,
                        style: AppTypography.caption
                            .copyWith(color: AppColors.textDim)),
                  ),
                  if (widget.pickReplacement != null && food.id != null)
                    SizedBox(
                      width: 46,
                      child: TextButton(
                        onPressed:
                            _busyItemId == null ? () => _swapItem(food) : null,
                        style: TextButton.styleFrom(
                            padding: EdgeInsets.zero,
                            minimumSize: const Size(0, 30)),
                        child: Text(
                            _busyItemId == food.id ? '...' : copy.swap,
                            style: AppTypography.label.copyWith(
                                fontSize: 11.5, color: AppColors.red)),
                      ),
                    ),
                ],
              ),
            ),
          const SizedBox(height: 10),
          Row(
            children: [
              if (widget.pickReplacement != null)
                TextButton(
                  onPressed: busy ? null : () => _swapMeal(meal),
                  child: Text(copy.swapMeal,
                      style: AppTypography.label
                          .copyWith(fontSize: 12, color: AppColors.red)),
                ),
            ],
          ),
          const SizedBox(height: 6),
          SizedBox(
            height: 38,
            child: OutlinedButton.icon(
              onPressed: busy ? null : () => _toggle(meal, !meal.eatenToday),
              icon: Icon(
                meal.eatenToday
                    ? Icons.check_circle_rounded
                    : Icons.radio_button_unchecked,
                size: 18,
                color:
                    meal.eatenToday ? AppColors.green : AppColors.textSecondary,
              ),
              label: Text(
                busy
                    ? '...'
                    : meal.eatenToday
                        ? '${copy.eaten} · ${copy.undo}'
                        : copy.markEaten,
                style: AppTypography.label.copyWith(
                  fontSize: 12,
                  color:
                      meal.eatenToday ? AppColors.green : AppColors.textPrimary,
                ),
              ),
              style: OutlinedButton.styleFrom(
                side: BorderSide(
                  color: meal.eatenToday
                      ? AppColors.green.withOpacity(0.45)
                      : AppColors.hairlineStrong,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
