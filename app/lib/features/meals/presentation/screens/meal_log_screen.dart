import 'package:flutter/material.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';
import 'package:intl/intl.dart';
import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../../../core/ui/widgets/pull_to_refresh.dart';
import '../../domain/entities/meal_entry.dart';
import '../../../targets/domain/entities/nutrition_target.dart';
import '../../../nutrition/domain/nutrition_plan.dart';

/// The client's day, by meal slot. Every entry shows the numbers it was logged
/// with; a free-text meal shows its own, never a zero.
///
/// With [onAddEntry] the screen is live. Without it (demo, goldens) it renders
/// the entries it was given and says plainly that nothing is saved.
class MealLogScreen extends StatelessWidget {
  const MealLogScreen({
    super.key,
    this.day,
    this.entries = const [],
    this.target,
    this.plan,
    this.onSwapFood,
    this.photos = const {},
    this.onAddEntry,
    this.onAddPhoto,
    this.onRefresh,
    this.onOpenEntry,
  });

  final DateTime? day;
  final List<MealEntry> entries;

  /// The coach's approved target. Null means he has not set one yet.
  final NutritionTarget? target;

  /// The plan the coach sent. Its meals are what each slot is meant to hold,
  /// and its day totals are the target when no separate target is set.
  final NutritionPlan? plan;

  /// Replaces one food of the plan with something he would rather eat.
  final void Function(PlanFood food)? onSwapFood;

  /// Meal slot -> number of photos the client sent for it.
  final Map<MealSlot, int> photos;

  final void Function(MealSlot slot)? onAddEntry;
  final void Function(MealSlot slot)? onAddPhoto;

  /// Reads the day again, on a pull from the top. Null when the screen has
  /// nothing to read, and then a pull does nothing.
  final Future<void> Function()? onRefresh;
  final void Function(MealEntry entry)? onOpenEntry;

  bool get _live => onAddEntry != null;
  DateTime get _day => day ?? DateTime.now();

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final totals = DailyTotals.of(entries);
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: PullToRefresh(
          onRefresh: onRefresh,
          child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          children: [
            Text(t.mealCheckIn, style: AppTypography.screenTitle),
            const SizedBox(height: 2),
            Text(_dateLine(context),
                style: AppTypography.subtitle
                    .copyWith(fontSize: 12.5, color: AppColors.textDim)),
            const SizedBox(height: 16),
            _summary(context, totals),
            const SizedBox(height: 18),
            for (final slot in MealSlot.values) ...[
              _slot(context, slot),
              const SizedBox(height: 12),
            ],
            if (!_live) ...[
              const SizedBox(height: 4),
              Text(t.demoFinishNote,
                  style:
                      AppTypography.caption.copyWith(color: AppColors.textDim)),
            ],
          ],
        )),
      ),
    );
  }

  /// The date in the app's language: "14 ديسمبر 2026" in Arabic, not "14 Dec".
  String _dateLine(BuildContext context) {
    final locale = Localizations.localeOf(context).toLanguageTag();
    return DateFormat.yMMMMd(locale).format(_day);
  }

  /// The plan's own meal for a slot, by the name the coach gave it, and by the
  /// order it was written in when the names are his own words.
  PlanMeal? mealFor(MealSlot slot) {
    final plan = this.plan;
    if (plan == null || plan.meals.isEmpty) return null;
    bool named(PlanMeal m, List<String> words) =>
        words.any((w) => m.name.toLowerCase().contains(w));
    for (final m in plan.meals) {
      final hit = switch (slot) {
        MealSlot.breakfast => named(m, ['فطار', 'إفطار', 'breakfast']),
        MealSlot.lunch => named(m, ['غدا', 'غداء', 'lunch']),
        MealSlot.dinner => named(m, ['عشا', 'عشاء', 'dinner']),
        MealSlot.snack => named(m, ['سناك', 'snack', 'وجبة خفيفة']),
      };
      if (hit) return m;
    }
    const order = [
      MealSlot.breakfast,
      MealSlot.lunch,
      MealSlot.snack,
      MealSlot.dinner
    ];
    final i = order.indexOf(slot);
    return i >= 0 && i < plan.meals.length ? plan.meals[i] : null;
  }

  Widget _summary(BuildContext context, DailyTotals totals) {
    final plan = this.plan;
    // With a plan and no separate target, the plan's own day totals are the
    // target: the server worked them out from the foods he was sent.
    final t = target ??
        (plan == null || plan.kcal <= 0
            ? null
            : NutritionTarget(
                id: '',
                source: 'plan',
                effectiveFrom: _day,
                energyKcal: plan.kcal.round(),
                proteinG: plan.protein.round(),
                carbG: plan.carbs.round(),
                fatG: plan.fat.round(),
              ));
    final pct = (t == null || t.energyKcal <= 0)
        ? null
        : (totals.energyKcal / t.energyKcal).clamp(0.0, 1.4);
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(totals.energyKcal.round().toString(),
                  style: AppTypography.stat.copyWith(fontSize: 30)),
              const SizedBox(width: 6),
              Padding(
                padding: const EdgeInsets.only(bottom: 5),
                child: Text(
                    t == null
                        ? AppLocalizations.of(context).kcalUnit
                        : AppLocalizations.of(context)
                            .kcalOfTarget(t.energyKcal.round()),
                    style: AppTypography.subtitle
                        .copyWith(fontSize: 12.5, color: AppColors.textDim)),
              ),
              const Spacer(),
              if (pct != null)
                Text('${(pct * 100).round()}%',
                    style: AppTypography.label
                        .copyWith(fontSize: 13, color: AppColors.red)),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: pct ?? 0,
              minHeight: 6,
              backgroundColor: const Color(0xFF1C1C1C),
              color: AppColors.red,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _macro(AppLocalizations.of(context).macroProtein, totals.proteinG,
                  t?.proteinG.toDouble()),
              const SizedBox(width: 14),
              _macro(AppLocalizations.of(context).macroCarb, totals.carbG,
                  t?.carbG.toDouble()),
              const SizedBox(width: 14),
              _macro(AppLocalizations.of(context).macroFat, totals.fatG,
                  t?.fatG.toDouble()),
              const Spacer(),
              if (t == null)
                Text(AppLocalizations.of(context).noTargetYet,
                    style: AppTypography.caption
                        .copyWith(color: AppColors.textDim)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _macro(String label, double value, double? target) {
    return Text(
      target == null
          ? '$label ${value.round()}'
          : '$label ${value.round()}/${target.round()}',
      style: AppTypography.caption
          .copyWith(fontSize: 11.5, color: AppColors.textSecondary),
    );
  }

  Widget _slot(BuildContext context, MealSlot slot) {
    final t = AppLocalizations.of(context);
    final slotEntries = entries.where((e) => e.slot == slot).toList()
      ..sort((a, b) => a.id.compareTo(b.id));
    final kcal = slotEntries.fold<double>(0, (sum, e) => sum + e.energyKcal);
    final photoCount = photos[slot] ?? 0;

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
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
              Text(_slotName(t, slot),
                  style: AppTypography.title.copyWith(fontSize: 15)),
              const SizedBox(width: 8),
              if (kcal > 0)
                Text(AppLocalizations.of(context).kcalValue('${kcal.round()}'),
                    style: AppTypography.caption
                        .copyWith(fontSize: 11, color: AppColors.textDim)),
              const Spacer(),
              if (photoCount > 0)
                const Padding(
                  padding: EdgeInsets.only(right: 6),
                  child: Icon(Icons.photo_camera_outlined,
                      size: 16, color: AppColors.textDim),
                ),
              IconButton(
                onPressed: onAddPhoto == null ? null : () => onAddPhoto!(slot),
                icon: const Icon(Icons.add_a_photo_outlined, size: 18),
                color: AppColors.textSecondary,
                visualDensity: VisualDensity.compact,
                tooltip: t.addPhoto,
              ),
              IconButton(
                onPressed: onAddEntry == null ? null : () => onAddEntry!(slot),
                icon: const Icon(Icons.add, size: 20),
                color: AppColors.red,
                visualDensity: VisualDensity.compact,
                tooltip: t.addFood,
              ),
            ],
          ),
          // What the coach put in this meal, before what he actually ate: the
          // plan is the reference the rest of the card is read against.
          if (mealFor(slot)?.foods.isNotEmpty ?? false) ...[
            const SizedBox(height: 4),
            for (final food in mealFor(slot)!.foods)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Row(
                  children: [
                    Expanded(
                      child: ScriptText(
                          food.nameAr?.trim().isNotEmpty == true
                              ? food.nameAr!
                              : food.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.bodyText.copyWith(
                              fontSize: 12.5, color: AppColors.textSecondary)),
                    ),
                    const SizedBox(width: 8),
                    Text('${food.amountG.round()} ${t.gramsUnit}',
                        style: AppTypography.caption
                            .copyWith(fontSize: 11, color: AppColors.textDim)),
                    const SizedBox(width: 8),
                    SizedBox(
                      width: 46,
                      child: Text('${(food.kcal ?? 0).round()}',
                          textAlign: TextAlign.end,
                          style: AppTypography.caption.copyWith(
                              fontSize: 11, color: AppColors.textDim)),
                    ),
                    if (onSwapFood != null && food.id != null)
                      SizedBox(
                        width: 42,
                        child: TextButton(
                          onPressed: () => onSwapFood!(food),
                          style: TextButton.styleFrom(
                              padding: EdgeInsets.zero,
                              minimumSize: const Size(0, 26)),
                          child: Text(t.swapFood,
                              style: AppTypography.label.copyWith(
                                  fontSize: 11, color: AppColors.red)),
                        ),
                      ),
                  ],
                ),
              ),
          ],
          if (slotEntries.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 2, bottom: 2),
              child: Text(t.nothingLogged,
                  style: AppTypography.caption
                      .copyWith(fontSize: 11.5, color: AppColors.textDim)),
            )
          else
            for (final e in slotEntries)
              InkWell(
                onTap: onOpenEntry == null ? null : () => onOpenEntry!(e),
                child: Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            ScriptText(e.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.bodyText
                                    .copyWith(fontSize: 13.5)),
                            const SizedBox(height: 1),
                            Text(
                                '${_amount(e.amount)} ${e.unit}'
                                '${e.foodId == null ? ' · ${t.ownNumbers}' : ''}',
                                style: AppTypography.caption.copyWith(
                                    fontSize: 11, color: AppColors.textDim)),
                          ],
                        ),
                      ),
                      Text('${e.energyKcal.round()}',
                          style: AppTypography.label.copyWith(fontSize: 12.5)),
                    ],
                  ),
                ),
              ),
        ],
      ),
    );
  }

  String _amount(double v) =>
      v == v.roundToDouble() ? v.round().toString() : v.toStringAsFixed(1);

  String _slotName(AppLocalizations t, MealSlot slot) {
    switch (slot) {
      case MealSlot.breakfast:
        return t.slotBreakfast;
      case MealSlot.lunch:
        return t.slotLunch;
      case MealSlot.dinner:
        return t.slotDinner;
      case MealSlot.snack:
        return t.slotSnack;
    }
  }
}
