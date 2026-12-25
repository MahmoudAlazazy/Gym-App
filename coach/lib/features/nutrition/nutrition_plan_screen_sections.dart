part of 'nutrition_plan_screen.dart';

extension _NutritionPlanScreenStateSections on _NutritionPlanScreenState {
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
}
