import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/ui/theme/app_colors.dart';
import '../../../core/ui/theme/app_typography.dart';
import '../../../core/ui/widgets/script_text.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../api_nutrition_repository.dart';
import '../food_category.dart';
import '../nutrition_math.dart';
import 'food_search_cubit.dart';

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
  late final FoodSearchCubit _cubit = FoodSearchCubit(source: widget.repository);

  bool _poolAsked = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_poolAsked) return;
    _poolAsked = true;
    // The catalogue's own page and one page per shelf, before he types: the
    // sheet opens on food, and a shelf costs no request after that.
    _cubit.loadPool(failedMessage: widget.l.nutLoadFailed);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    _cubit.close();
    super.dispose();
  }

  void _onChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () => _search(value));
  }

  Future<void> _search(String query) => _cubit.search(
        query,
        failedMessage: AppLocalizations.of(context).nutLoadFailed,
      );

  @override
  Widget build(BuildContext context) {
    final l = widget.l;
    return BlocBuilder<FoodSearchCubit, FoodSearchState>(
      bloc: _cubit,
      builder: (context, state) => _sheet(l, state),
    );
  }

  Widget _sheet(AppLocalizations l, FoodSearchState state) {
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
            _shelves(l, state),
            Expanded(child: _list(l, state)),
          ],
        ),
      ),
    );
  }

  /// The shelves the coach picks from. The catalogue has no category column,
  /// so a shelf is read from the food's name (see [FoodCategory]).
  Widget _shelves(AppLocalizations l, FoodSearchState state) {
    return SizedBox(
      height: 34,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: [
          _shelfChip(l.foodCatAll, 'all', state.shelf),
          for (final shelf in FoodCategory.shelves)
            _shelfChip(shelf.label(l), shelf.id, state.shelf),
        ],
      ),
    );
  }

  Widget _shelfChip(String label, String id, String shelf) {
    final picked = shelf == id;
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 6),
      child: GestureDetector(
        onTap: () => _cubit.selectShelf(id),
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

  Widget _list(AppLocalizations l, FoodSearchState state) {
    if (state.loading) {
      return const Center(child: CircularProgressIndicator(color: AppColors.red));
    }
    if (state.error != null) {
      return Center(
        child: TextButton(
          onPressed: () => _search(_controller.text),
          child: Text(l.nutRetry, style: AppTypography.label.copyWith(color: AppColors.red)),
        ),
      );
    }
    if (state.rows.isEmpty) {
      return Center(child: Text(l.nutNoFoods, style: AppTypography.subtitle));
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
      itemCount: state.rows.length,
      separatorBuilder: (_, __) => const Divider(color: AppColors.divider, height: 1),
      itemBuilder: (context, index) {
        final food = state.rows[index];
        return ListTile(
          contentPadding: EdgeInsets.zero,
          title: ScriptText(food.displayName,
              style: AppTypography.bodyText.copyWith(fontSize: 14), maxLines: 2),
          subtitle: Text(
            '${round1(food.kcal)} ${l.nutKcal} ${l.nutPer100}',
            style: AppTypography.caption.copyWith(color: AppColors.textDim),
          ),
          onTap: () => Navigator.pop(context, food),
        );
      },
    );
  }
}
