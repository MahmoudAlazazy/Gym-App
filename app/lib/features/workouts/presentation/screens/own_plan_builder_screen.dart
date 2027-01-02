import 'package:flutter/material.dart';

import '../../../../core/ui/widgets/remote_photo.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../../catalogue/domain/entities/catalogue_exercise.dart';
import '../../data/datasources/api_own_workout_source.dart';
import '../widgets/exercise_title.dart';
import '../own_plan_builder_controller.dart';
import '../widgets/own_plan_parts.dart';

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
  late final OwnPlanBuilderController _page = OwnPlanBuilderController(
    initialTitle: widget.initialTitle,
    initialItems: widget.initialItems,
  );

  @override
  void dispose() {
    _page.dispose();
    super.dispose();
  }

  Future<void> _addExercises() async {
    final pick = widget.pickExercises;
    if (pick == null) return;
    final picked = await pick();
    if (picked == null || picked.isEmpty || !mounted) return;
    _page.addPicked(picked);
  }

  Future<void> _save() async {
    final source = widget.source;
    if (!_page.canSave || source == null) return;
    _page.setSaving(true);
    _page.setError(null);
    try {
      final data = await source.create(
          OwnWorkoutDraft(title: _page.title.text.trim(), items: _page.items));
      final assignment = data['assignment'];
      final id = assignment is Map ? '${assignment['id'] ?? ''}' : '';
      if (!mounted) return;
      widget.onSaved?.call(id);
      Navigator.of(context).maybePop(true);
    } catch (_) {
      if (!mounted) return;
      _page.setSaving(false);
      _page.setError(AppLocalizations.of(context).saveThatFailed);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _page,
      builder: (context, _) => _pageView(context),
    );
  }

  Widget _pageView(BuildContext context) {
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
                  // His header: إلغاء on one side, the title in the middle, حفظ
                  // on the other.
                  GestureDetector(
                    onTap: () => Navigator.of(context).maybePop(),
                    behavior: HitTestBehavior.opaque,
                    child: Text('إلغاء',
                        style: AppTypography.label.copyWith(
                            fontSize: 14, color: AppColors.textSecondary)),
                  ),
                  Expanded(
                    child: Center(
                      child: ScriptText('إنشاء روتين',
                          style: AppTypography.title.copyWith(fontSize: 16),
                          maxLines: 1),
                    ),
                  ),
                  SizedBox(
                    height: 38,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.red,
                        disabledBackgroundColor: AppColors.surfaceAlt,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                        padding: const EdgeInsets.symmetric(horizontal: 18),
                      ),
                      onPressed: _page.canSave ? _save : null,
                      child: _page.saving
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: Colors.white),
                            )
                          : Text('حفظ',
                              style: AppTypography.label.copyWith(
                                  fontSize: 13, color: Colors.white)),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _page.title,
                      onChanged: (_) => _page.retitle(),
                      textInputAction: TextInputAction.done,
                      style: AppTypography.title.copyWith(fontSize: 18),
                      decoration: InputDecoration(
                        hintText: 'عنوان الروتين',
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
                ],
              ),
            ),
            const Divider(height: 1, thickness: 1, color: AppColors.hairline),
            if (_page.error != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                child: Text(_page.error!,
                    style: AppTypography.caption
                        .copyWith(fontSize: 12, color: AppColors.red)),
              ),
            Expanded(
              child: _page.items.isEmpty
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
                      itemCount: _page.items.length,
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
    final item = _page.items[index];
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
                        PlanFactChip(l.setsWord, '${item.sets}'),
                        const SizedBox(width: 8),
                        PlanFactChip(
                            l.repsWord,
                            arabic
                                ? '${item.repHigh}–${item.repLow}'
                                : '${item.repLow}–${item.repHigh}'),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 4),
              // His overflow: the row's own menu, where removing the exercise
              // and adding another set live.
              PopupMenuButton<String>(
                key: ValueKey('exercise-menu-$index'),
                icon: const Icon(Icons.more_vert_rounded,
                    size: 18, color: AppColors.textDim),
                color: AppColors.surfaceAlt,
                onSelected: (value) {
                  if (value == 'remove') _page.remove(index);
                  if (value == 'set') {
                    _page.replace(
                        index,
                        item.copyWith(
                            sets: item.sets >= 20 ? item.sets : item.sets + 1));
                  }
                },
                itemBuilder: (context) => [
                  PopupMenuItem(
                      value: 'set',
                      child: Text(l.addSet,
                          style: AppTypography.label.copyWith(fontSize: 13))),
                  PopupMenuItem(
                      value: 'remove',
                      child: Text('حذف التمرين',
                          style: AppTypography.label
                              .copyWith(fontSize: 13, color: AppColors.red))),
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),
          // His two chips side by side: the rest and the note.
          Row(
            children: [
              Expanded(child: _restChip(l, index, item)),
              const SizedBox(width: 8),
              Expanded(child: _noteChip(index, item)),
            ],
          ),
          const SizedBox(height: 8),
          _tableHeader(l, arabic),
          for (var set = 1; set <= item.sets; set++)
            _setRow(set, item, index, arabic),
          TextButton.icon(
            onPressed: () => _page.replace(
                index,
                item.copyWith(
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

  String _clock(int seconds) =>
      '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';

  Widget _restChip(AppLocalizations l, int index, OwnWorkoutItem item) =>
      GestureDetector(
        key: ValueKey('rest-chip-$index'),
        behavior: HitTestBehavior.opaque,
        onTap: () => _pickRest(index, item),
        child: _chipBox(
          icon: Icons.timer_outlined,
          label: '${l.restLabel}: ${_clock(item.restSeconds)}',
        ),
      );

  Widget _noteChip(int index, OwnWorkoutItem item) => GestureDetector(
        key: ValueKey('note-chip-$index'),
        behavior: HitTestBehavior.opaque,
        onTap: () => _writeNote(index, item),
        child: _chipBox(
          icon: Icons.sticky_note_2_outlined,
          label: (item.note?.trim().isNotEmpty ?? false)
              ? item.note!.trim()
              : 'ملاحظة',
          filled: item.note?.trim().isNotEmpty ?? false,
        ),
      );

  Widget _chipBox(
          {required IconData icon,
          required String label,
          bool filled = false}) =>
      Container(
        height: 38,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: AppColors.surfaceAlt,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
              color: filled ? AppColors.red : AppColors.hairline),
        ),
        child: Row(
          children: [
            Icon(icon, size: 15, color: AppColors.red),
            const SizedBox(width: 6),
            Expanded(
              child: ScriptText(label,
                  style: AppTypography.label.copyWith(
                      fontSize: 12,
                      color: filled
                          ? AppColors.textPrimary
                          : AppColors.textSecondary),
                  maxLines: 1),
            ),
          ],
        ),
      );

  /// The rest, picked from the values a coach actually uses.
  Future<void> _pickRest(int index, OwnWorkoutItem item) async {
    const choices = [30, 45, 60, 90, 120, 180, 240];
    final picked = await showModalBottomSheet<int>(
      context: context,
      backgroundColor: AppColors.surfaceAlt,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(18))),
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            for (final seconds in choices)
              ListTile(
                key: ValueKey('rest-$seconds'),
                title: Text(_clock(seconds),
                    style: AppTypography.bodyText.copyWith(fontSize: 14)),
                trailing: seconds == item.restSeconds
                    ? const Icon(Icons.check, size: 18, color: AppColors.red)
                    : null,
                onTap: () => Navigator.of(context).pop(seconds),
              ),
          ],
        ),
      ),
    );
    if (picked == null) return;
    _page.replace(index, item.copyWith(restSeconds: picked));
  }

  /// His ملاحظة: one line about this movement, saved with the routine.
  Future<void> _writeNote(int index, OwnWorkoutItem item) async {
    final controller = TextEditingController(text: item.note ?? '');
    final text = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surfaceAlt,
        title: Text('ملاحظة',
            style: AppTypography.title.copyWith(fontSize: 16)),
        content: TextField(
          key: const ValueKey('note-field'),
          controller: controller,
          autofocus: true,
          maxLength: 300,
          maxLines: 3,
          style: AppTypography.bodyText.copyWith(fontSize: 14),
          decoration: const InputDecoration(
            hintText: 'اكتب ملاحظة عن التمرين',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('إلغاء'),
          ),
          TextButton(
            key: const ValueKey('note-save'),
            onPressed: () => Navigator.of(context).pop(controller.text),
            child: const Text('حفظ'),
          ),
        ],
      ),
    );
    if (text == null) return;
    _page.replace(index, item.copyWith(note: text.trim()));
  }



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
    _page.setWeight(index, item, value);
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
