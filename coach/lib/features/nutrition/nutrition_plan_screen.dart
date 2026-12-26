import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'di/nutrition_module.dart';
import '../../core/ui/theme/app_colors.dart';
import '../../core/ui/theme/app_typography.dart';
import '../../core/ui/widgets/primary_button.dart';
import '../../core/ui/widgets/screen_header.dart';
import '../../core/ui/widgets/script_text.dart';
import '../../core/ui/widgets/section_card.dart';
import '../../l10n/generated/app_localizations.dart';
import 'api_nutrition_repository.dart';
import 'nutrition_math.dart';
import 'presentation/nutrition_plan_cubit.dart';
import 'widgets/nutrition_total_card.dart';
import 'nutrition_plan.dart';
import 'widgets/food_search_sheet.dart';

part 'nutrition_plan_screen_sections.dart';

/// The repository this screen reads with when its caller did not hand it one:
/// the one the nutrition module holds, built over the app's single API client.
///
/// The plan feature is API-only, so a build on the demo wiring has no repository
/// and the screen says so. It does not build a client of its own: a second client
/// is a second token refresh on the same expired session.
ApiNutritionRepository? defaultNutritionRepository() => nutritionRepositoryOrNull();

/// One client's nutrition plan, built out of the food catalogue.
///
/// The coach names the plan, adds meals, searches the catalogue for the food in
/// each one and sets its amount; the running total sits above his thumb the whole
/// time. Saving keeps a draft, sending is what the client sees, and sending again
/// after an edit updates the plan he is already following.
///
/// The plan itself is [NutritionPlanCubit]'s. What stays here is what only a
/// screen can own: the text fields being typed in, the dialogs, and which sheet
/// is open.
class NutritionPlanScreen extends StatefulWidget {
  const NutritionPlanScreen({
    super.key,
    required this.clientId,
    required this.clientName,
    this.repository,
  });

  final String clientId;
  final String clientName;
  final NutritionPlanSource? repository;

  @override
  State<NutritionPlanScreen> createState() => _NutritionPlanScreenState();
}

class _NutritionPlanScreenState extends State<NutritionPlanScreen> {
  NutritionPlanCubit? _cubit;
  ApiNutritionRepository? _repo;
  bool _wired = false;
  final TextEditingController _title = TextEditingController();
  final TextEditingController _note = TextEditingController();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // The repository comes from the scope, which is only readable once the
    // widget is attached: the first read happens here, not in initState.
    if (_wired) return;
    _wired = true;
    final l = AppLocalizations.of(context);
    // The catalogue sheet searches foods, which is the concrete repository's
    // job; the cubit only needs to read and write the plan.
    _repo = widget.repository is ApiNutritionRepository
        ? widget.repository as ApiNutritionRepository
        : defaultNutritionRepository();
    _cubit = NutritionPlanCubit(
      widget.repository ?? _repo,
      clientId: widget.clientId,
      clientName: widget.clientName,
      defaultTitle: '${widget.clientName} — ${l.nutTitle}',
    )..load();
  }

  @override
  void dispose() {
    _title.dispose();
    _note.dispose();
    _cubit?.close();
    super.dispose();
  }

  static double? scaled(double? per100, double grams) => scaledPer100(per100, grams);

  /// The two fields are typed in by the coach, so they are the screen's. They
  /// are filled from the plan the first time it arrives, and never overwritten
  /// after that: what he has typed wins until he saves it.
  void _fillFields(NutritionPlan? plan) {
    if (plan == null) return;
    if (_title.text.isEmpty) _title.text = plan.title;
    if (_note.text.isEmpty) _note.text = plan.note;
  }

  Future<void> _addMeal(AppLocalizations l) async {
    final name = await _ask(l.nutMealName, '');
    if (name == null) return;
    _cubit?.addMeal(name);
  }

  Future<void> _editMealNote(PlanMeal meal, AppLocalizations l) async {
    final note = await _ask(l.nutMealNote, meal.note, multiline: true);
    if (note == null) return;
    _cubit?.setMealNote(meal, note);
  }

  Future<void> _addFood(PlanMeal meal, AppLocalizations l) async {
    final repo = _repo;
    if (repo == null) return;
    final food = await showModalBottomSheet<FoodRow>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.sheet,
      builder: (_) => FoodSearchSheet(repository: repo, l: l),
    );
    if (food == null || !mounted) return;
    final grams = await _askGrams(l, initial: 100, name: food.displayName, food: food);
    if (grams == null) return;
    _cubit?.addFood(meal, food, grams);
  }

  Future<void> _editAmount(PlanItem item, AppLocalizations l) async {
    final grams = await _askGrams(l, initial: item.amountG, name: item.displayName);
    if (grams == null) return;
    _cubit?.setAmount(item, grams);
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
    final cubit = _cubit;
    if (cubit == null) return const SizedBox.shrink();
    return BlocProvider<NutritionPlanCubit>.value(
      value: cubit,
      child: BlocConsumer<NutritionPlanCubit, NutritionPlanState>(
        listener: (context, state) => _fillFields(state.plan),
        builder: (context, state) => Scaffold(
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
                      if (state.plan?.isSent == true)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: AppColors.green.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(l.nutSent,
                              style: AppTypography.caption.copyWith(color: AppColors.green)),
                        ),
                    ],
                  ),
                ),
                Expanded(child: _body(l, state)),
                _bottomBar(l, state),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _bar(Color color) => Container(height: 7, color: color);

  TextStyle _barLabel() =>
      AppTypography.caption.copyWith(fontSize: 9.5, color: AppColors.textDim);

  Widget _bottomBar(AppLocalizations l, NutritionPlanState state) {
    final plan = state.plan;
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
                onPressed: state.busy ? null : () => _commit(send: false),
                child: Text(l.nutSave,
                    style: AppTypography.label.copyWith(color: AppColors.textSecondary)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          PrimaryButton(
            label: state.busy ? l.nutSaving : (plan.isSent ? l.nutResend : l.nutSend),
            onPressed: state.busy ? null : () => _commit(send: true),
          ),
          if (state.flash != null) ...[
            const SizedBox(height: 6),
            Text(
              state.flash == NutritionPlanFlash.sent ? l.nutSentNow : l.nutSavedDraft,
              style: AppTypography.caption.copyWith(color: AppColors.green),
            ),
          ],
        ],
      ),
    );
  }

  void _commit({required bool send}) {
    _cubit?.commit(send: send, title: _title.text, note: _note.text);
  }
}

/// The catalogue search, on the same endpoint and the same rows the client app
/// reads, so a food means one thing in both apps.
