part of 'nutrition_plan_screen.dart';

extension _NutritionPlanScreenStateSections on _NutritionPlanScreenState {
  Widget _body(AppLocalizations l, NutritionPlanState state) {
    final plan = state.plan;
    if (state.loading) {
      return const Center(child: CircularProgressIndicator(color: AppColors.red));
    }
    if (state.failure != null && plan == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(l.nutLoadFailed, style: AppTypography.bodyText, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              PrimaryButton(label: l.nutRetry, expanded: false, height: 42, onPressed: () => context.read<NutritionPlanCubit>().load()),
            ],
          ),
        ),
      );
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 18),
      children: [
        NutritionTotalCard(plan: plan!),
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
        if (plan!.meals.isEmpty)
          SectionCard(child: Text(l.nutEmpty, style: AppTypography.subtitle)),
        for (final meal in plan!.meals) ...[
          _mealCard(plan!, meal, l),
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
                onPressed: () => context.read<NutritionPlanCubit>().removeMeal(meal),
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
                      onPressed: () => context.read<NutritionPlanCubit>().removeItem(meal, item),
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
