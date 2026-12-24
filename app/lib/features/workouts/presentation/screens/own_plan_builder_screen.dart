import 'package:flutter/material.dart';

import '../../../../core/ui/widgets/remote_photo.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../../catalogue/domain/entities/catalogue_exercise.dart';
import '../../data/datasources/api_own_workout_source.dart';
import '../widgets/exercise_title.dart';

/// His own workout, being built.
///
/// The card is the shape he approved: the exercise's still and its name, the
/// prescription as two labelled chips, the rest with a minus and a plus, then one
/// row per set with the rep range in two boxes and the weight in one, a tick per
/// set, and "add a set" under the table. "Add an exercise" is pinned at the
/// bottom and Save sits in the header beside the name he types.
///
/// It writes through [ApiOwnWorkoutSource], which only ever touches a workout
/// whose created_by is him.
class OwnPlanBuilderScreen extends StatefulWidget {
  const OwnPlanBuilderScreen({
    super.key,
    this.source,
    this.pickExercises,
    this.initialTitle,
    this.initialItems = const [],
    this.onSaved,
  });

  final ApiOwnWorkoutSource? source;

  /// Opens the catalogue picker and returns the rows he chose. Null in a golden.
  final Future<List<CatalogueExercise>?> Function()? pickExercises;

  final String? initialTitle;
  final List<OwnWorkoutItem> initialItems;
  final void Function(String assignmentId)? onSaved;

  @override
  State<OwnPlanBuilderScreen> createState() => _OwnPlanBuilderScreenState();
}

class _OwnPlanBuilderScreenState extends State<OwnPlanBuilderScreen> {
  late final TextEditingController _title =
      TextEditingController(text: widget.initialTitle ?? '');
  late final List<OwnWorkoutItem> _items = [...widget.initialItems];
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  bool get _canSave =>
      _title.text.trim().length >= 2 && _items.isNotEmpty && !_saving;

  Future<void> _addExercises() async {
    final pick = widget.pickExercises;
    if (pick == null) return;
    final picked = await pick();
    if (picked == null || picked.isEmpty || !mounted) return;
    setState(() {
      for (final exercise in picked) {
        if (_items.any((i) => i.catalogueId == exercise.id)) continue;
        _items.add(OwnWorkoutItem(
          name: exercise.name,
          nameAr: exercise.nameAr,
          catalogueId: exercise.id,
          stillUrl: exercise.mediaUrl,
        ));
      }
    });
  }

  Future<void> _save() async {
    final source = widget.source;
    if (!_canSave || source == null) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final data = await source
          .create(OwnWorkoutDraft(title: _title.text.trim(), items: _items));
      final assignment = data['assignment'];
      final id = assignment is Map ? '${assignment['id'] ?? ''}' : '';
      if (!mounted) return;
      widget.onSaved?.call(id);
      Navigator.of(context).maybePop(true);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = AppLocalizations.of(context).saveThatFailed;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final arabic = Localizations.localeOf(context).languageCode == 'ar';
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => Navigator.of(context).maybePop(),
                    child: Icon(
                        Directionality.of(context) == TextDirection.rtl
                            ? Icons.chevron_right
                            : Icons.chevron_left,
                        size: 26,
                        color: Colors.white),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: _title,
                      onChanged: (_) => setState(() {}),
                      textInputAction: TextInputAction.done,
                      style: AppTypography.title.copyWith(fontSize: 18),
                      decoration: InputDecoration(
                        hintText: l.ownPlanNameHint,
                        hintStyle: AppTypography.title
                            .copyWith(fontSize: 18, color: AppColors.textDim),
                        isDense: true,
                        contentPadding:
                            const EdgeInsets.symmetric(vertical: 10),
                        border: const UnderlineInputBorder(
                          borderSide: BorderSide(color: AppColors.hairline),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  SizedBox(
                    height: 40,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.red,
                        disabledBackgroundColor: AppColors.surfaceAlt,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                        padding: const EdgeInsets.symmetric(horizontal: 18),
                      ),
                      onPressed: _canSave ? _save : null,
                      child: _saving
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: Colors.white),
                            )
                          : Text(l.savePlan,
                              style: AppTypography.label
                                  .copyWith(fontSize: 13, color: Colors.white)),
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, thickness: 1, color: AppColors.hairline),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                child: Text(_error!,
                    style: AppTypography.caption
                        .copyWith(fontSize: 12, color: AppColors.red)),
              ),
            Expanded(
              child: _items.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 32),
                        child: Text(l.ownPlanEmptyBody,
                            textAlign: TextAlign.center,
                            style: AppTypography.subtitle.copyWith(
                                fontSize: 13,
                                height: 1.6,
                                color: AppColors.textSecondary)),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 90),
                      itemCount: _items.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 14),
                      itemBuilder: (context, i) => _card(context, i, arabic),
                    ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
              child: GestureDetector(
                onTap: _addExercises,
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.red, width: 1.4),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.add_rounded,
                          size: 20, color: AppColors.red),
                      const SizedBox(width: 8),
                      Text(l.addExercise,
                          style: AppTypography.label
                              .copyWith(fontSize: 14, color: AppColors.red)),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _card(BuildContext context, int index, bool arabic) {
    final l = AppLocalizations.of(context);
    final item = _items[index];
    final raw = arabic && (item.nameAr?.trim().isNotEmpty ?? false)
        ? item.nameAr!.trim()
        : item.name;
    final name = ScriptText.isLatin(raw) ? displayExerciseName(raw) : raw;
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 6),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.hairline),
      ),
      child: Column(
        children: [
          Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  width: 46,
                  height: 46,
                  color: Colors.white,
                  child: item.stillUrl == null
                      ? const Icon(Icons.fitness_center_rounded,
                          size: 18, color: AppColors.textDim)
                      : RemotePhoto(item.stillUrl!, fit: BoxFit.cover),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: arabic
                      ? CrossAxisAlignment.end
                      : CrossAxisAlignment.start,
                  children: [
                    ScriptText(name,
                        textAlign: arabic ? TextAlign.right : TextAlign.left,
                        softWrap: true,
                        style: AppTypography.title
                            .copyWith(fontSize: 16, height: 1.2)),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: arabic
                          ? MainAxisAlignment.end
                          : MainAxisAlignment.start,
                      children: [
                        _fact(l.setsWord, '${item.sets}'),
                        const SizedBox(width: 8),
                        _fact(
                            l.repsWord,
                            arabic
                                ? '${item.repHigh}–${item.repLow}'
                                : '${item.repLow}–${item.repHigh}'),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: () => setState(() => _items.removeAt(index)),
                child: const Padding(
                  padding: EdgeInsets.all(4),
                  child: Icon(Icons.close_rounded,
                      size: 18, color: AppColors.textDim),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _restRow(l, index, item),
          const SizedBox(height: 8),
          _tableHeader(l, arabic),
          for (var set = 1; set <= item.sets; set++)
            _setRow(set, item, index, arabic),
          TextButton.icon(
            onPressed: () => setState(() => _items[index] = item.copyWith(
                sets: item.sets >= 20 ? item.sets : item.sets + 1)),
            icon: const Icon(Icons.add_rounded,
                size: 16, color: AppColors.textSecondary),
            label: Text(l.addSet,
                style: AppTypography.label
                    .copyWith(fontSize: 12, color: AppColors.textSecondary)),
          ),
        ],
      ),
    );
  }

  Widget _fact(String label, String value) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: AppColors.surfaceAlt,
          borderRadius: BorderRadius.circular(9),
          border: Border.all(color: AppColors.hairline),
        ),
        child: Row(
          children: [
            Text(label,
                style: AppTypography.caption
                    .copyWith(fontSize: 11, color: AppColors.textDim)),
            const SizedBox(width: 6),
            Text(value, style: AppTypography.title.copyWith(fontSize: 15)),
          ],
        ),
      );

  Widget _restRow(AppLocalizations l, int index, OwnWorkoutItem item) {
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 6, 10, 6),
      decoration: BoxDecoration(
        color: AppColors.surfaceAlt,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(Icons.timer_outlined, size: 15, color: AppColors.red),
          const SizedBox(width: 6),
          Text(l.restLabel,
              style: AppTypography.label
                  .copyWith(fontSize: 12, color: AppColors.textSecondary)),
          const Spacer(),
          _step(Icons.remove_rounded, () {
            if (item.restSeconds <= 0) return;
            setState(() => _items[index] = item.copyWith(
                restSeconds: (item.restSeconds - 15).clamp(0, 600)));
          }),
          SizedBox(
            width: 62,
            child: Text(
                '${item.restSeconds ~/ 60}:${(item.restSeconds % 60).toString().padLeft(2, '0')}',
                textAlign: TextAlign.center,
                style: AppTypography.title.copyWith(fontSize: 14)),
          ),
          _step(Icons.add_rounded, () {
            if (item.restSeconds >= 600) return;
            setState(() => _items[index] = item.copyWith(
                restSeconds: (item.restSeconds + 15).clamp(0, 600)));
          }),
        ],
      ),
    );
  }

  Widget _step(IconData icon, VoidCallback onTap) => GestureDetector(
        onTap: onTap,
        child: Container(
          width: 32,
          height: 30,
          decoration: BoxDecoration(
            color: AppColors.surfaceCard,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, size: 16, color: Colors.white),
        ),
      );

  Widget _tableHeader(AppLocalizations l, bool arabic) {
    final style =
        AppTypography.caption.copyWith(fontSize: 9.5, color: AppColors.textDim);
    return Padding(
      padding: const EdgeInsets.only(bottom: 6, top: 2),
      child: Row(
        children: [
          SizedBox(
              width: 58,
              child: Text(l.setColumnWord,
                  style: style, textAlign: TextAlign.center)),
          const SizedBox(width: 5),
          Expanded(
            flex: 2,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(l.previousColumnWord, style: style),
            ),
          ),
          const SizedBox(width: 5),
          Expanded(
            flex: 3,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(l.rangeColumnWord, style: style),
                  const SizedBox(width: 3),
                  const Icon(Icons.swap_horiz_rounded,
                      size: 11, color: AppColors.red),
                ],
              ),
            ),
          ),
          const SizedBox(width: 5),
          Expanded(
            flex: 3,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(l.kgColumnWord, style: style),
                  const SizedBox(width: 3),
                  const Icon(Icons.unfold_more_rounded,
                      size: 11, color: AppColors.red),
                ],
              ),
            ),
          ),
          const SizedBox(width: 5),
          const SizedBox(width: 40),
        ],
      ),
    );
  }

  Widget _setRow(int set, OwnWorkoutItem item, int index, bool arabic) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          SizedBox(
            width: 58,
            child: Text('$set',
                textAlign: TextAlign.center,
                style: AppTypography.title
                    .copyWith(fontSize: 14, color: AppColors.textSecondary)),
          ),
          const SizedBox(width: 5),
          // What he lifted last time: nothing to show until the card reads the
          // plan's previous numbers, which the API already returns.
          Expanded(
            flex: 2,
            child: Text('-',
                textAlign: TextAlign.center,
                style: AppTypography.title
                    .copyWith(fontSize: 14, color: AppColors.textDim)),
          ),
          const SizedBox(width: 5),
          Expanded(
            flex: 3,
            child: Row(
              children: [
                Expanded(child: _box('${item.repHigh}')),
                const SizedBox(width: 4),
                Expanded(child: _box('${item.repLow}')),
              ],
            ),
          ),
          const SizedBox(width: 5),
          Expanded(
            flex: 3,
            child: GestureDetector(
              onTap: () => _editWeight(index, item),
              child: _box(item.weightKg == null ? '' : _kg(item.weightKg!),
                  alignEnd: true, trailing: Icons.unfold_more_rounded),
            ),
          ),
          const SizedBox(width: 5),
          Container(
            width: 40,
            height: 48,
            decoration: BoxDecoration(
              color: AppColors.surfaceAlt,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.hairline),
            ),
            child: const Icon(Icons.check_rounded,
                size: 19, color: AppColors.textDim),
          ),
        ],
      ),
    );
  }

  static String _kg(double kg) =>
      kg == kg.roundToDouble() ? '${kg.round()}' : kg.toStringAsFixed(1);

  /// The weight he types, one dialog per set row's value: the same number is the
  /// plan's target for that exercise.
  Future<void> _editWeight(int index, OwnWorkoutItem item) async {
    final controller = TextEditingController(
        text: item.weightKg == null ? '' : _kg(item.weightKg!));
    final value = await showDialog<double?>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text(AppLocalizations.of(context).kgColumnWord,
            style: AppTypography.title.copyWith(fontSize: 16)),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          style: AppTypography.title.copyWith(fontSize: 18),
          decoration: const InputDecoration(hintText: '0'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(AppLocalizations.of(context).doneWord,
                style: AppTypography.label
                    .copyWith(fontSize: 13, color: AppColors.textSecondary)),
          ),
          TextButton(
            onPressed: () => Navigator.of(context)
                .pop(double.tryParse(controller.text.trim())),
            child: Text(AppLocalizations.of(context).saveWord,
                style: AppTypography.label
                    .copyWith(fontSize: 13, color: AppColors.red)),
          ),
        ],
      ),
    );
    if (!mounted || value == null) return;
    setState(
        () => _items[index] = item.copyWith(weightKg: value.clamp(0, 1000)));
  }

  Widget _box(String value, {bool alignEnd = false, IconData? trailing}) {
    return Container(
      height: 48,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      decoration: BoxDecoration(
        color: AppColors.surfaceAlt,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.hairline),
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisAlignment: alignEnd
              ? MainAxisAlignment.spaceBetween
              : MainAxisAlignment.center,
          children: [
            Text(value,
                style: AppTypography.title.copyWith(
                    fontSize: 18,
                    color: value.isEmpty ? AppColors.textDim : Colors.white)),
            if (trailing != null) ...[
              const SizedBox(width: 6),
              Icon(trailing, size: 12, color: AppColors.textDim),
            ],
          ],
        ),
      ),
    );
  }
}
