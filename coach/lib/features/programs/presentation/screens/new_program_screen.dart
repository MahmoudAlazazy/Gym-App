import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/di/app_scope.dart';
import '../../../../core/error/app_exception.dart';
import '../../../../core/error/coach_error_text.dart';
import '../../../../core/network/api_config.dart';
import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/coach_field.dart';
import '../../../../core/ui/widgets/primary_button.dart';
import '../../../../core/ui/widgets/screen_header.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../../catalogue/data/catalogue_repository.dart';
import '../../../catalogue/domain/catalogue_exercise.dart';
import '../../../sessions/domain/coach_session.dart';
import '../../domain/training_program.dart';

/// Writes a program on one page: what it is called, how long it runs, and the
/// days it is made of, each carrying the exercises the coach picked out of the
/// catalogue.
///
/// The exercises come from the API's catalogue with its own pictures. Saving
/// goes to the API in the order the data needs: the program first, then one
/// session per day, then the day grid that points each day at its session. A
/// step that fails leaves the earlier ones saved and says so, rather than
/// reporting a save that did not happen.
class NewProgramScreen extends StatefulWidget {
  const NewProgramScreen({super.key});

  @override
  State<NewProgramScreen> createState() => _NewProgramScreenState();
}

class _ExerciseDraft {
  _ExerciseDraft(this.exercise);

  final CatalogueExercise exercise;
  int sets = 3;
  String reps = '10';
  int rest = 60;
}

class _DayDraft {
  String name = '';
  final List<_ExerciseDraft> exercises = [];
}

class _NewProgramScreenState extends State<NewProgramScreen> {
  final _title = TextEditingController();
  final _notes = TextEditingController();
  final List<_DayDraft> _days = [_DayDraft(), _DayDraft(), _DayDraft()];
  int _weeks = 4;
  bool _saving = false;
  String? _error;
  CatalogueRepository? _catalogue;
  bool _wired = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_wired) return;
    _wired = true;
    _catalogue = AppScope.of(context).catalogue;
  }

  @override
  void dispose() {
    _title.dispose();
    _notes.dispose();
    super.dispose();
  }

  void _setDayCount(int count) {
    setState(() {
      while (_days.length > count) {
        _days.removeLast();
      }
      while (_days.length < count) {
        _days.add(_DayDraft());
      }
    });
  }

  Future<void> _pickExercises(int dayIndex) async {
    final catalogue = _catalogue;
    final l = AppLocalizations.of(context);
    if (catalogue == null) {
      setState(() => _error = l.newProgramCatalogueNeedsServer);
      return;
    }
    final picked = await showModalBottomSheet<List<CatalogueExercise>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      builder: (_) => _CataloguePicker(repository: catalogue),
    );
    if (picked == null || picked.isEmpty || !mounted) return;
    setState(() {
      final day = _days[dayIndex];
      for (final exercise in picked) {
        if (day.exercises.any((row) => row.exercise.id == exercise.id)) {
          continue;
        }
        day.exercises.add(_ExerciseDraft(exercise));
      }
    });
  }

  Future<void> _save() async {
    final l = AppLocalizations.of(context);
    final scope = AppScope.of(context);
    final title = _title.text.trim();
    if (title.length < 2) {
      setState(() => _error = l.newProgramNeedName);
      return;
    }
    final days = <(int, _DayDraft)>[
      for (var i = 0; i < _days.length; i++)
        if (_days[i].exercises.isNotEmpty) (i, _days[i]),
    ];
    if (days.isEmpty) {
      setState(() => _error = l.newProgramNeedExercise);
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    String? programId;
    try {
      programId = await scope.programs.createProgram(
        title: title,
        weeks: _weeks,
        notes: _notes.text.trim().isEmpty ? null : _notes.text.trim(),
      );
      final grid = <ProgramDay>[];
      for (final (index, day) in days) {
        final label = day.name.trim();
        final sessionTitle = label.isEmpty
            ? '$title · ${l.newProgramDay(index + 1)}'
            : '$title · $label';
        final workoutId = await scope.sessions.saveSession(
          title: sessionTitle,
          level: 'intermediate',
          exercises: [
            for (final draft in day.exercises)
              SessionExercise(
                name: draft.exercise.name,
                sets: draft.sets,
                reps: draft.reps,
                restSeconds: draft.rest,
                targetMuscle: draft.exercise.targetMuscle,
                mediaPath: draft.exercise.mediaPath,
              ),
          ],
        );
        grid.add(ProgramDay(
          weekIndex: 1,
          dayOfWeek: index + 1,
          label: label.isEmpty ? null : label,
          workoutId: workoutId,
        ));
      }
      await scope.programs.saveDays(programId, grid);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on AppException catch (error) {
      if (!mounted) return;
      debugPrint('program save failed: $error');
      setState(() {
        _saving = false;
        _error = programId == null
            ? l.newProgramSaveFailed(coachErrorText(l, error))
            : l.newProgramDaysNotSaved(coachErrorText(l, error));
      });
    } catch (error) {
      if (!mounted) return;
      debugPrint('program save failed: $error');
      setState(() {
        _saving = false;
        _error = programId == null
            ? l.newProgramSaveFailed(coachErrorText(l, error))
            : l.newProgramDaysNotSaved(coachErrorText(l, error));
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final added = _days.where((day) => day.exercises.isNotEmpty).length;
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 6, 16, 0),
              child: Row(
                children: [
                  BackChevron(onTap: () => Navigator.of(context).maybePop()),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(l.newProgramTitle,
                        style: AppTypography.title.copyWith(fontSize: 20)),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 18),
                children: [
                  CoachField(
                      label: l.newProgramName,
                      hint: l.newProgramNameHint,
                      controller: _title),
                  const SizedBox(height: 12),
                  CoachField(
                    label: l.newProgramDescription,
                    hint: l.newProgramDescriptionHint,
                    controller: _notes,
                    maxLines: 2,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: _Stepper(
                          label: l.newProgramWeeks,
                          value: '$_weeks',
                          onMinus: _weeks > 1
                              ? () => setState(() => _weeks -= 1)
                              : null,
                          onPlus: _weeks < 52
                              ? () => setState(() => _weeks += 1)
                              : null,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _Stepper(
                          label: l.newProgramDaysPerWeek,
                          value: '${_days.length}',
                          onMinus: _days.length > 1
                              ? () => _setDayCount(_days.length - 1)
                              : null,
                          onPlus: _days.length < 7
                              ? () => _setDayCount(_days.length + 1)
                              : null,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Container(width: 3, height: 13, color: AppColors.red),
                      const SizedBox(width: 7),
                      Text(l.newProgramDays,
                          style: AppTypography.sectionTitle
                              .copyWith(fontSize: 13)),
                      const SizedBox(width: 7),
                      Text(
                        l.newProgramDaysAdded(added, _days.length),
                        style: AppTypography.caption
                            .copyWith(fontSize: 10, color: AppColors.textDim),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  for (var i = 0; i < _days.length; i++) ...[
                    if (i > 0) const SizedBox(height: 9),
                    _dayCard(l, i),
                  ],
                  const SizedBox(height: 9),
                  GestureDetector(
                    onTap: _days.length < 7
                        ? () => _setDayCount(_days.length + 1)
                        : null,
                    behavior: HitTestBehavior.opaque,
                    child: Container(
                      height: 46,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0x33FFFFFF)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.add_rounded,
                              size: 16, color: AppColors.textMuted),
                          const SizedBox(width: 5),
                          Text(l.newProgramAddDay,
                              style: AppTypography.caption
                                  .copyWith(fontSize: 11.5)),
                        ],
                      ),
                    ),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 14),
                    ScriptText(
                      _error!,
                      style: AppTypography.caption.copyWith(
                          fontSize: 11.5, color: const Color(0xFFFF8A8F)),
                    ),
                  ],
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
              decoration: const BoxDecoration(
                color: AppColors.surface,
                border: Border(top: BorderSide(color: AppColors.hairline)),
              ),
              child: PrimaryButton(
                label: l.newProgramSave,
                height: 50,
                onPressed: _saving ? null : _save,
                icon: _saving
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white),
                      )
                    : null,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _dayCard(AppLocalizations l, int index) {
    final day = _days[index];
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 11, 12, 12),
      decoration: BoxDecoration(
        color: const Color(0xFF111111),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0x17FFFFFF)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(l.newProgramDay(index + 1),
                  style: AppTypography.title.copyWith(fontSize: 12.5)),
              const SizedBox(width: 8),
              Expanded(
                child: TextFormField(
                  initialValue: day.name,
                  onChanged: (value) => day.name = value,
                  textInputAction: TextInputAction.next,
                  style: AppTypography.caption
                      .copyWith(fontSize: 11.5, color: AppColors.textSecondary),
                  decoration: InputDecoration(
                    isDense: true,
                    hintText: l.newProgramDayNameHint,
                    hintStyle: AppTypography.caption
                        .copyWith(fontSize: 11.5, color: AppColors.textDim),
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: day.exercises.isEmpty
                      ? const Color(0xFF181818)
                      : const Color(0x22E6171F),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: day.exercises.isEmpty
                        ? const Color(0x1FFFFFFF)
                        : const Color(0x4DE6171F),
                  ),
                ),
                child: Text(
                  l.programExercisesCount(day.exercises.length),
                  style: AppTypography.caption.copyWith(
                    fontSize: 9,
                    color: day.exercises.isEmpty
                        ? AppColors.textMuted
                        : const Color(0xFFFF5A60),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              for (var e = 0; e < day.exercises.length; e++)
                _exerciseChip(day, e),
              GestureDetector(
                onTap: () => _pickExercises(index),
                behavior: HitTestBehavior.opaque,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(9),
                        border: Border.all(color: const Color(0x33FFFFFF)),
                      ),
                      child: const Icon(Icons.add_rounded,
                          size: 14, color: AppColors.textMuted),
                    ),
                    const SizedBox(width: 6),
                    Text(l.newProgramAddExercise,
                        style: AppTypography.caption
                            .copyWith(fontSize: 9.5, color: AppColors.textDim)),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _exerciseChip(_DayDraft day, int index) {
    final draft = day.exercises[index];
    return GestureDetector(
      onTap: () => _editExercise(day, index),
      onLongPress: () => setState(() => day.exercises.removeAt(index)),
      behavior: HitTestBehavior.opaque,
      child: _Thumb(path: draft.exercise.mediaPath, size: 40),
    );
  }

  Future<void> _editExercise(_DayDraft day, int index) async {
    final l = AppLocalizations.of(context);
    final draft = day.exercises[index];
    var sets = draft.sets;
    var reps = draft.reps;
    var rest = draft.rest;
    final repsController = TextEditingController(text: draft.reps);
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: ScriptText(draft.exercise.name,
            style: AppTypography.title.copyWith(fontSize: 15)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: _Stepper(
                    label: l.newProgramSets,
                    value: '$sets',
                    onMinus: sets > 1 ? () => sets -= 1 : null,
                    onPlus: sets < 20 ? () => sets += 1 : null,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _Stepper(
                    label: l.newProgramRest,
                    value: '$rest',
                    onMinus: rest >= 15 ? () => rest -= 15 : null,
                    onPlus: rest < 600 ? () => rest += 15 : null,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: repsController,
              onChanged: (value) => reps = value,
              style: AppTypography.caption.copyWith(fontSize: 12),
              decoration:
                  InputDecoration(labelText: l.newProgramReps, isDense: true),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: ScriptText(l.newProgramRemove,
                style: AppTypography.caption
                    .copyWith(fontSize: 12, color: AppColors.red)),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: ScriptText(l.newProgramDone,
                style: AppTypography.caption.copyWith(fontSize: 12)),
          ),
        ],
      ),
    );
    if (saved == null) return;
    if (!saved) {
      setState(() => day.exercises.removeAt(index));
      return;
    }
    setState(() {
      draft.sets = sets;
      draft.reps = reps.trim().isEmpty ? draft.reps : reps.trim();
      draft.rest = rest;
    });
  }
}

/// A number with a minus and a plus. Used for weeks, days and the sets of an
/// exercise, so the three read the same way.
class _Stepper extends StatelessWidget {
  const _Stepper(
      {required this.label, required this.value, this.onMinus, this.onPlus});

  final String label;
  final String value;
  final VoidCallback? onMinus;
  final VoidCallback? onPlus;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: AppTypography.caption
                .copyWith(fontSize: 9.5, color: AppColors.textDim)),
        const SizedBox(height: 6),
        Container(
          height: 42,
          padding: const EdgeInsets.symmetric(horizontal: 6),
          decoration: BoxDecoration(
            color: const Color(0xFF151515),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0x17FFFFFF)),
          ),
          child: Row(
            children: [
              _step(Icons.remove_rounded, onMinus),
              Expanded(
                child: Center(
                  child: Text(value,
                      style: AppTypography.title.copyWith(fontSize: 14)),
                ),
              ),
              _step(Icons.add_rounded, onPlus),
            ],
          ),
        ),
      ],
    );
  }

  Widget _step(IconData icon, VoidCallback? onTap) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: 26,
        height: 34,
        child: Icon(icon,
            size: 15,
            color: onTap == null ? AppColors.textDim : AppColors.textPrimary),
      ),
    );
  }
}

/// The catalogue's picture for an exercise, or an empty tile when the catalogue
/// holds none. A borrowed photo would be a different exercise.
class _Thumb extends StatelessWidget {
  const _Thumb({required this.path, required this.size});

  final String? path;
  final double size;

  @override
  Widget build(BuildContext context) {
    final value = path;
    return ClipRRect(
      borderRadius: BorderRadius.circular(9),
      child: SizedBox(
        width: size,
        height: size,
        child: value == null || value.isEmpty
            ? Container(
                color: AppColors.surfaceAlt,
                child: const Icon(Icons.image_not_supported_outlined,
                    size: 14, color: AppColors.textDim),
              )
            : Image.network(
                '${ApiConfig.normalizedBaseUrl}$value',
                fit: BoxFit.cover,
                errorBuilder: (context, error, stack) => Container(
                  color: AppColors.surfaceAlt,
                  child: const Icon(Icons.image_not_supported_outlined,
                      size: 14, color: AppColors.textDim),
                ),
              ),
      ),
    );
  }
}

/// Search the catalogue and pick the exercises for one day.
class _CataloguePicker extends StatefulWidget {
  const _CataloguePicker({required this.repository});

  final CatalogueRepository repository;

  @override
  State<_CataloguePicker> createState() => _CataloguePickerState();
}

class _CataloguePickerState extends State<_CataloguePicker> {
  final _search = TextEditingController();
  final Set<String> _selected = {};
  final Map<String, CatalogueExercise> _chosen = {};
  Timer? _debounce;
  List<CatalogueExercise> _items = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final page =
          await widget.repository.loadExercises(query: _search.text, limit: 60);
      if (!mounted) return;
      setState(() {
        _items = page.items;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        // The catalogue did not load: say that, not what the socket said.
        debugPrint('catalogue load failed: $error');
        _error = coachErrorText(AppLocalizations.of(context), error);
      });
    }
  }

  void _onSearch(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 320), _load);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final arabic = Localizations.localeOf(context).languageCode == 'ar';
    return Padding(
      padding:
          EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.82,
        child: Column(
          children: [
            const SizedBox(height: 10),
            Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                    color: const Color(0x33FFFFFF),
                    borderRadius: BorderRadius.circular(4))),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Row(
                children: [
                  Expanded(
                      child: Text(l.newProgramPickerTitle,
                          style: AppTypography.title.copyWith(fontSize: 16))),
                  GestureDetector(
                    onTap: () =>
                        Navigator.of(context).pop(_chosen.values.toList()),
                    behavior: HitTestBehavior.opaque,
                    child: Text(
                      l.newProgramDone,
                      style: AppTypography.caption.copyWith(
                          fontSize: 12,
                          color: AppColors.red,
                          fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
              child: TextField(
                controller: _search,
                onChanged: _onSearch,
                style: AppTypography.caption.copyWith(fontSize: 12.5),
                decoration: InputDecoration(
                  hintText: l.newProgramSearch,
                  isDense: true,
                  prefixIcon: const Icon(Icons.search_rounded,
                      size: 18, color: AppColors.textDim),
                  filled: true,
                  fillColor: const Color(0xFF151515),
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none),
                ),
              ),
            ),
            Expanded(
              child: _loading
                  ? const Center(
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: AppColors.red))
                  : _error != null
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: ScriptText(_error!,
                                textAlign: TextAlign.center,
                                style: AppTypography.caption
                                    .copyWith(fontSize: 12)),
                          ),
                        )
                      : _items.isEmpty
                          ? Center(
                              child: ScriptText(l.newProgramNoMatches,
                                  style: AppTypography.caption
                                      .copyWith(fontSize: 12)),
                            )
                          : ListView.separated(
                              padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                              itemCount: _items.length,
                              separatorBuilder: (_, __) =>
                                  const SizedBox(height: 6),
                              itemBuilder: (context, index) {
                                final exercise = _items[index];
                                final picked = _selected.contains(exercise.id);
                                return GestureDetector(
                                  onTap: () => setState(() {
                                    if (picked) {
                                      _selected.remove(exercise.id);
                                      _chosen.remove(exercise.id);
                                    } else {
                                      _selected.add(exercise.id);
                                      _chosen[exercise.id] = exercise;
                                    }
                                  }),
                                  behavior: HitTestBehavior.opaque,
                                  child: Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      color: picked
                                          ? const Color(0x1AE6171F)
                                          : const Color(0xFF141414),
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                          color: picked
                                              ? const Color(0x66E6171F)
                                              : const Color(0x14FFFFFF)),
                                    ),
                                    child: Row(
                                      children: [
                                        _Thumb(
                                            path: exercise.mediaPath, size: 42),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                exercise.nameIn(arabic),
                                                maxLines: 2,
                                                style: AppTypography.caption
                                                    .copyWith(
                                                        fontSize: 12,
                                                        color: AppColors
                                                            .textPrimary),
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                [
                                                  exercise.bodyPartIn(arabic),
                                                  exercise.equipmentIn(arabic),
                                                ]
                                                    .whereType<String>()
                                                    .join(' · '),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: AppTypography.caption
                                                    .copyWith(
                                                        fontSize: 10,
                                                        color:
                                                            AppColors.textDim),
                                              ),
                                            ],
                                          ),
                                        ),
                                        Icon(
                                          picked
                                              ? Icons.check_circle_rounded
                                              : Icons
                                                  .add_circle_outline_rounded,
                                          size: 20,
                                          color: picked
                                              ? AppColors.red
                                              : AppColors.textDim,
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
            ),
          ],
        ),
      ),
    );
  }
}
