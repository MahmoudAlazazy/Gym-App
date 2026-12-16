import 'package:flutter/material.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';
import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/demo_badge.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../domain/entities/workout_draft.dart';
import '../../domain/plan_seed.dart';
import '../../domain/usecases/workout_usecases.dart';
import '../widgets/exercise_title.dart';

/// One picked exercise inside a workout being built.
class BuilderItem {
  BuilderItem({
    required this.catalogueId,
    required this.name,
    this.sets = 3,
    this.reps = '10',
    this.restSeconds = 60,
  });

  final String catalogueId;
  final String name;
  int sets;
  String reps;
  int restSeconds;
}

/// Coach-side workout builder: the picked exercises with sets, reps and rest,
/// reorder and remove, then save. The coach authors it; the client never does.
class WorkoutBuilderScreen extends StatefulWidget {
  const WorkoutBuilderScreen({
    super.key,
    this.title = 'Push Day',
    this.items = const [],
    this.onAddExercises,
    this.onSave,
    this.createWorkout,
    this.seed,
  });

  final String title;
  final List<BuilderItem> items;
  final VoidCallback? onAddExercises;
  final void Function(String title, List<BuilderItem> items)? onSave;

  /// When set, Save writes the workout and its exercises to Supabase.
  final CreateWorkout? createWorkout;

  /// What the client answered, when the coach is building a plan for him. Null
  /// opens the builder exactly as it was: blank, with no invented goal.
  final PlanSeed? seed;

  @override
  State<WorkoutBuilderScreen> createState() => _WorkoutBuilderScreenState();
}

class _WorkoutBuilderScreenState extends State<WorkoutBuilderScreen> {
  late final List<BuilderItem> _items = _seeded(widget.items);
  late final TextEditingController _title =
      TextEditingController(text: widget.seed?.title ?? widget.title);
  bool _saving = false;

  /// The coach's starting numbers, applied only to exercises he has not touched
  /// yet: an item still carrying the builder's own defaults takes the seed's.
  List<BuilderItem> _seeded(List<BuilderItem> items) {
    final seed = widget.seed;
    if (seed == null) return [...items];
    return [
      for (final item in items)
        if (item.sets == 3 && item.reps == '10' && item.restSeconds == 60)
          BuilderItem(
            catalogueId: item.catalogueId,
            name: item.name,
            sets: seed.sets,
            reps: '${seed.reps}',
            restSeconds: seed.restSeconds,
          )
        else
          item,
    ];
  }

  Future<void> _save() async {
    final title = _title.text.trim();
    if (title.isEmpty) {
      _toast('Give the workout a name first.');
      return;
    }
    final createWorkout = widget.createWorkout;
    if (createWorkout == null) {
      // Demo mode: nothing is written anywhere, and the screen says so.
      widget.onSave?.call(title, _items);
      _toast('Demo mode: this workout was not saved.');
      return;
    }
    setState(() => _saving = true);
    final result = await createWorkout(WorkoutDraft(
      title: title,
      items: [
        for (final i in _items)
          WorkoutItemDraft(
            catalogueId: i.catalogueId,
            name: i.name,
            sets: i.sets,
            reps: i.reps,
            restSeconds: i.restSeconds,
          ),
      ],
    ));
    if (!mounted) return;
    setState(() => _saving = false);
    result.fold(
      (_) {
        widget.onSave?.call(title, _items);
        Navigator.of(context).maybePop();
      },
      (error) => _toast(AppLocalizations.of(context).workoutSaveFailed),
    );
  }

  void _toast(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(message), backgroundColor: AppColors.surfaceCard));
  }

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => Navigator.of(context).maybePop(),
                    child: const Icon(Icons.arrow_back,
                        size: 22, color: Colors.white),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Row(
                      children: [
                        Flexible(
                          child: Text(AppLocalizations.of(context).newWorkout,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style:
                                  AppTypography.title.copyWith(fontSize: 19)),
                        ),
                        if (widget.createWorkout == null) ...[
                          const SizedBox(width: 8),
                          const DemoBadge(),
                        ],
                      ],
                    ),
                  ),
                  Text(
                      AppLocalizations.of(context).exerciseCount(_items.length),
                      style: AppTypography.subtitle.copyWith(fontSize: 12.5)),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
              child: Container(
                height: 48,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  color: AppColors.surfaceDeep,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.hairline),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.edit_outlined,
                        size: 17, color: AppColors.textSecondary),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _title,
                        style: AppTypography.label.copyWith(fontSize: 14),
                        decoration: InputDecoration(
                          isDense: true,
                          border: InputBorder.none,
                          hintText:
                              AppLocalizations.of(context).workoutNameHint,
                          hintStyle:
                              AppTypography.subtitle.copyWith(fontSize: 13),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (widget.seed != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                child: Row(
                  children: [
                    const Icon(Icons.assignment_ind_outlined,
                        size: 15, color: AppColors.textSecondary),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        widget.seed!.summary,
                        style: AppTypography.subtitle.copyWith(fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ),
            Expanded(
              child: _items.isEmpty
                  ? Center(
                      child: Text(AppLocalizations.of(context).noExercisesYet,
                          style: AppTypography.subtitle.copyWith(fontSize: 13)),
                    )
                  : ReorderableListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
                      itemCount: _items.length,
                      onReorder: (from, to) => setState(() {
                        if (to > from) to -= 1;
                        _items.insert(to, _items.removeAt(from));
                      }),
                      itemBuilder: (context, i) =>
                          _itemCard(i, key: ValueKey(_items[i].catalogueId)),
                    ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
              child: SizedBox(
                height: 44,
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: widget.onAddExercises,
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: AppColors.hairlineStrong),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  icon: const Icon(Icons.add, size: 18, color: Colors.white),
                  label: Text(AppLocalizations.of(context).addExercises,
                      style: AppTypography.label.copyWith(fontSize: 13.5)),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
              child: SizedBox(
                height: 46,
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _saving ? null : _save,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.red,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  child: Text(
                      _saving
                          ? AppLocalizations.of(context).savingWorkout
                          : AppLocalizations.of(context).saveWorkout,
                      style: AppTypography.label.copyWith(
                          fontSize: 14.5, fontWeight: FontWeight.w700)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _itemCard(int i, {required Key key}) {
    final item = _items[i];
    return Container(
      key: key,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.hairline),
      ),
      child: Column(
        children: [
          Row(
            children: [
              ReorderableDragStartListener(
                index: i,
                child: const Icon(Icons.drag_indicator,
                    size: 18, color: AppColors.textDim),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ScriptText(displayExerciseName(item.name),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.label.copyWith(fontSize: 14)),
              ),
              GestureDetector(
                onTap: () => setState(() => _items.removeAt(i)),
                child:
                    const Icon(Icons.close, size: 16, color: AppColors.textDim),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _stepper('Sets', '${item.sets}',
                  onMinus: () {
                    if (item.sets > 1) setState(() => item.sets--);
                  },
                  onPlus: () => setState(() => item.sets++)),
              const SizedBox(width: 10),
              _valueField('Reps', item.reps,
                  onChanged: (v) => setState(() => item.reps = v)),
              const SizedBox(width: 10),
              _stepper('Rest (s)', '${item.restSeconds}',
                  onMinus: () {
                    if (item.restSeconds >= 15)
                      setState(() => item.restSeconds -= 15);
                  },
                  onPlus: () => setState(() => item.restSeconds += 15)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _stepper(String label, String value,
      {required VoidCallback onMinus, required VoidCallback onPlus}) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: AppTypography.subtitle.copyWith(fontSize: 10.5)),
          const SizedBox(height: 4),
          Container(
            height: 34,
            decoration: BoxDecoration(
              color: AppColors.surfaceInset,
              borderRadius: BorderRadius.circular(9),
              border: Border.all(color: AppColors.hairline),
            ),
            child: Row(
              children: [
                _tap(Icons.remove, onMinus),
                Expanded(
                  child: Center(
                    child: Text(value,
                        style: AppTypography.label.copyWith(fontSize: 13.5)),
                  ),
                ),
                _tap(Icons.add, onPlus),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _valueField(String label, String value,
      {required ValueChanged<String> onChanged}) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: AppTypography.subtitle.copyWith(fontSize: 10.5)),
          const SizedBox(height: 4),
          Container(
            height: 34,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.surfaceInset,
              borderRadius: BorderRadius.circular(9),
              border: Border.all(color: AppColors.hairline),
            ),
            child: TextFormField(
              initialValue: value,
              onChanged: onChanged,
              textAlign: TextAlign.center,
              style: AppTypography.label.copyWith(fontSize: 13.5),
              decoration: const InputDecoration(
                  isDense: true, border: InputBorder.none),
            ),
          ),
        ],
      ),
    );
  }

  Widget _tap(IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: 30,
        height: 34,
        child: Icon(icon, size: 15, color: AppColors.textSecondary),
      ),
    );
  }
}
