import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/ui/theme/app_colors.dart';
import '../../../core/ui/theme/app_typography.dart';
import '../../../core/ui/widgets/script_text.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../api_nutrition_repository.dart';
import '../food_category.dart';
import '../nutrition_math.dart';
import '../nutrition_plan.dart';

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
            '${round1(food.kcal)} ${l.nutKcal} ${l.nutPer100}',
            style: AppTypography.caption.copyWith(color: AppColors.textDim),
          ),
          onTap: () => Navigator.pop(context, food),
        );
      },
    );
  }
}
