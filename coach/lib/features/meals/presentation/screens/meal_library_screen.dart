import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/meals_repository.dart';
import '../../di/meals_module.dart';
import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/coach_header.dart';
import '../../../../core/ui/widgets/load_states.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../domain/coach_meal.dart';
import '../meals_cubit.dart';
import 'meal_editor_screen.dart';
import '../../../../core/ui/widgets/network_photo.dart';

/// The coach's own meals: what he puts together once and hands to every client
/// who needs it.
class MealLibraryScreen extends StatelessWidget {
  const MealLibraryScreen({super.key, this.controller, this.demo = false});

  final MealsCubit? controller;
  final bool demo;

  @override
  Widget build(BuildContext context) {
    final controller = this.controller;
    if (controller == null) return _body(context, null);
    return BlocBuilder<MealsCubit, MealsState>(
        bloc: controller, builder: (_, __) => _body(context, controller));
  }

  Widget _body(BuildContext context, MealsCubit? controller) {
    final l = AppLocalizations.of(context);
    final meals = controller?.meals ?? const <CoachMeal>[];

    return Scaffold(
      backgroundColor: AppColors.background,
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.red,
        foregroundColor: Colors.white,
        onPressed: () => _openEditor(context),
        child: const Icon(Icons.add, size: 26),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 0),
              child: CoachHeader(
                eyebrow: l.navMeals,
                title: l.mealsTitle,
                demo: demo,
                trailing: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.hairline),
                  ),
                  child: ScriptText('${controller?.total ?? meals.length}',
                      style: AppTypography.title.copyWith(
                          fontSize: 15, color: AppColors.textSecondary)),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: TextField(
                onChanged: (value) => controller?.searchTyped(value),
                style: AppTypography.label.copyWith(fontSize: 13.5),
                decoration: InputDecoration(
                  hintText: l.mealsSearch,
                  prefixIcon: const Icon(Icons.search_rounded,
                      size: 19, color: AppColors.textDim),
                  contentPadding: const EdgeInsets.symmetric(vertical: 13),
                ),
              ),
            ),
            Expanded(child: _content(context, l, controller, meals)),
          ],
        ),
      ),
    );
  }

  Widget _content(
    BuildContext context,
    AppLocalizations l,
    MealsCubit? controller,
    List<CoachMeal> meals,
  ) {
    if (controller?.hasFailed ?? false) {
      return Center(
        child: LoadErrorState(
          title: l.loadErrorTitle,
          message: l.loadErrorBody,
          retryLabel: l.retry,
          onRetry: controller?.busy ?? false ? null : () => controller?.load(),
        ),
      );
    }
    if (meals.isEmpty) {
      // Nothing found for what he typed is not the same as a library he has
      // not filled yet: only the second one offers him a new meal.
      final noMeals = (controller?.query.trim().isEmpty ?? true);
      return Center(
        child: EmptyState(
          icon: Icons.restaurant_menu_rounded,
          title: noMeals ? l.mealsTitle : l.noSearchResults,
          body: noMeals ? l.mealsEmpty : null,
          action: noMeals
              ? TextButton(
                  onPressed: () => _openEditor(context),
                  child: ScriptText(l.newMeal,
                      style: AppTypography.label
                          .copyWith(fontSize: 13, color: AppColors.red)),
                )
              : null,
        ),
      );
    }
    // The library is read a page at a time: scrolling near the end asks for the
    // next one, so a coach with a long library reads what he scrolls to.
    return NotificationListener<ScrollNotification>(
      onNotification: (note) {
        if (note.metrics.axis == Axis.vertical &&
            note.metrics.extentAfter < 400 &&
            (controller?.state.hasMore ?? false)) {
          controller?.loadMore();
        }
        return false;
      },
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 92),
        itemCount: meals.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (context, index) =>
            _card(context, l, controller, meals[index]),
      ),
    );
  }

  Widget _card(
    BuildContext context,
    AppLocalizations l,
    MealsCubit? controller,
    CoachMeal meal,
  ) {
    final photo =
        meal.photoPath == null ? null : controller?.photoUrl(meal.photoPath!);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _openEditor(context, meal: meal),
      child: Container(
        padding: const EdgeInsets.fromLTRB(10, 10, 14, 10),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.hairline),
        ),
        child: Row(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: AppColors.surfaceRaised,
                borderRadius: BorderRadius.circular(12),
              ),
              clipBehavior: Clip.antiAlias,
              child: photo == null
                  ? const Icon(Icons.restaurant_outlined,
                      size: 20, color: AppColors.textDim)
                  : NetworkPhoto(
                      url: photo,
                      fit: BoxFit.cover,
                      decodeWidth:
                          (56 * MediaQuery.of(context).devicePixelRatio)
                              .round(),
                      // A picture that does not answer is the same case as no
                      // picture: the tile's own mark, not Flutter's red X.
                      fallback: const Icon(Icons.restaurant_outlined,
                          size: 20, color: AppColors.textDim)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // The row speaks the language the app is in, like every
                  // other screen: Arabic first only when the screen is Arabic.
                  ScriptText(
                      meal.displayName(
                          Directionality.of(context) == TextDirection.rtl),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.title.copyWith(fontSize: 15)),
                  const SizedBox(height: 4),
                  // Three facts, three widgets: a single Arabic string mixing
                  // digits and words lets bidi attach a number to the wrong
                  // macro, and a coach reads these numbers. The gap between
                  // them is space, not a character: a separator character
                  // dangles at the end of the line when the row wraps.
                  Wrap(
                    spacing: 10,
                    runSpacing: 3,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      _macro(l,
                          l.macroProtein('${meal.proteinG?.round() ?? '—'}')),
                      _macro(l, l.macroCarbs('${meal.carbsG?.round() ?? '—'}')),
                      _macro(l, l.macroFat('${meal.fatG?.round() ?? '—'}')),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                ScriptText('${meal.kcal.round()}',
                    style: AppTypography.screenTitle.copyWith(
                        fontSize: 22,
                        height: 1,
                        fontStyle: FontStyle.normal,
                        color: AppColors.red)),
                const SizedBox(height: 2),
                ScriptText(l.kcalLabel,
                    style: AppTypography.caption.copyWith(fontSize: 9)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _macro(AppLocalizations l, String text) => ScriptText(
        text,
        style: AppTypography.caption.copyWith(fontSize: 10.5),
      );

  Future<void> _openEditor(BuildContext context, {CoachMeal? meal}) async {
    final controller = this.controller;
    final repository = mealsContainer<MealsRepository>();
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => MealEditorScreen(
            repository: repository, meal: meal, controller: controller),
      ),
    );
    await controller?.reload();
  }
}
