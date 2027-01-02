// The two filter sheets the exercise library opens: the muscle groups, and the
// equipment. Each tile draws the app's own body diagram with its group lit, or
// the app's own icon for the kit, and the red button carries the count the
// catalogue answers for the pending choice.
import 'package:flutter/material.dart';

import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../../workouts/presentation/widgets/muscle_map_body.dart';
import '../exercise_terms.dart' show bodyPartName, equipmentName;

/// What a sheet answers: a code to filter by, or a cleared filter.
class FilterChoice {
  const FilterChoice(this.code, {this.cleared = false});
  final String? code;
  final bool cleared;
}

/// One group of the muscle sheet: his three headings, in his order.
class MuscleGroup {
  const MuscleGroup(this.title, this.codes);
  final String title;
  final List<String> codes;
}

/// The body part codes the catalogue stores, grouped the way his reference
/// groups them.
const List<MuscleGroup> muscleGroups = [
  MuscleGroup('الجزء العلوي', [
    'chest',
    'back',
    'shoulders',
    'upper arms',
    'lower arms',
    'neck',
  ]),
  MuscleGroup('الجزء السفلي', ['upper legs', 'lower legs']),
  MuscleGroup('أخرى', ['waist', 'cardio', 'full body']),
];

/// Which body-map slugs light up for a body part, and which side of the body
/// draws them. The paths are the ones the muscle map already ships.
const Map<String, (String, Set<String>)> _muscleOf = {
  'chest': ('front', {'chest'}),
  'back': ('back', {'lats', 'trapezius'}),
  'shoulders': ('front', {'deltoids'}),
  'upper arms': ('front', {'biceps', 'triceps'}),
  'lower arms': ('front', {'forearm'}),
  'neck': ('front', {'neck'}),
  'upper legs': ('back', {'quadriceps', 'hamstrings', 'glutes', 'adductors'}),
  'lower legs': ('back', {'calves'}),
  'waist': ('front', {'abs', 'obliques'}),
};

/// The kit's own marks, from the app's icon set.
const Map<String, IconData> _iconOf = {
  'body weight': Icons.accessibility_new_rounded,
  'machine': Icons.precision_manufacturing_outlined,
  'dumbbell': Icons.fitness_center_rounded,
  'barbell': Icons.straighten_rounded,
  'cable': Icons.cable_rounded,
  'band': Icons.waves_rounded,
  'kettlebell': Icons.sports_gymnastics_rounded,
  'plate': Icons.donut_large_rounded,
  'cardio': Icons.directions_run_rounded,
  'full body': Icons.person_rounded,
};

Future<FilterChoice?> showMuscleSheet(
  BuildContext context, {
  required String? current,
  required Future<int> Function(String? code) countFor,
}) =>
    _showFilterSheet(
      context,
      title: 'المجموعة العضلية',
      codes: [for (final group in muscleGroups) ...group.codes],
      groups: muscleGroups,
      current: current,
      countFor: countFor,
      tile: (context, code) => _muscleTile(context, code),
    );

Future<FilterChoice?> showEquipmentSheet(
  BuildContext context, {
  required String? current,
  required Future<int> Function(String? code) countFor,
  required List<String> options,
}) =>
    _showFilterSheet(
      context,
      title: 'الأدوات',
      codes: options,
      groups: [MuscleGroup('', options)],
      current: current,
      countFor: countFor,
      tile: (context, code) => _equipmentTile(context, code),
    );

Widget _muscleTile(BuildContext context, String code) {
  final art = _muscleOf[code];
  return SizedBox(
    height: 92,
    child: art == null
        ? Icon(_iconOf[code] ?? Icons.fitness_center_rounded,
            size: 30, color: AppColors.textSecondary)
        : FittedBox(
            fit: BoxFit.contain,
            child: MuscleMapBody(
              side: art.$1,
              primary: art.$2,
              height: 92,
            ),
          ),
  );
}

Widget _equipmentTile(BuildContext context, String code) => SizedBox(
      height: 92,
      child: Icon(_iconOf[code] ?? Icons.fitness_center_rounded,
          size: 32, color: AppColors.textSecondary),
    );

Future<FilterChoice?> _showFilterSheet(
  BuildContext context, {
  required String title,
  required List<String> codes,
  required List<MuscleGroup> groups,
  required String? current,
  required Future<int> Function(String? code) countFor,
  required Widget Function(BuildContext, String) tile,
}) {
  return showModalBottomSheet<FilterChoice>(
    context: context,
    backgroundColor: AppColors.sheet,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
    builder: (context) => _FilterSheetBody(
      title: title,
      codes: codes,
      groups: groups,
      current: current,
      countFor: countFor,
      tile: tile,
    ),
  );
}

class _FilterSheetBody extends StatefulWidget {
  const _FilterSheetBody({
    required this.title,
    required this.codes,
    required this.groups,
    required this.current,
    required this.countFor,
    required this.tile,
  });

  final String title;
  final List<String> codes;
  final List<MuscleGroup> groups;
  final String? current;
  final Future<int> Function(String? code) countFor;
  final Widget Function(BuildContext, String) tile;

  @override
  State<_FilterSheetBody> createState() => _FilterSheetBodyState();
}

class _FilterSheetBodyState extends State<_FilterSheetBody> {
  String? _chosen;
  int? _count;
  bool _counting = true;

  @override
  void initState() {
    super.initState();
    _chosen = widget.current;
    _count = null;
    _refresh();
  }

  Future<void> _refresh() async {
    setState(() => _counting = true);
    final n = await widget.countFor(_chosen);
    if (!mounted) return;
    setState(() {
      _count = n;
      _counting = false;
    });
  }

  void _pick(String code) {
    setState(() => _chosen = _chosen == code ? null : code);
    _refresh();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final arabic = Localizations.localeOf(context).languageCode == 'ar';
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.86),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
              child: Row(
                children: [
                  Expanded(
                    child: Text(widget.title,
                        style: AppTypography.title.copyWith(fontSize: 18)),
                  ),
                  GestureDetector(
                    onTap: () => Navigator.of(context)
                        .pop(const FilterChoice(null, cleared: true)),
                    behavior: HitTestBehavior.opaque,
                    child: Text(l.programsFilterClear,
                        style: AppTypography.caption.copyWith(
                            fontSize: 12, color: AppColors.textSecondary)),
                  ),
                ],
              ),
            ),
            Flexible(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                children: [
                  for (final group in widget.groups) ...[
                    if (group.title.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(0, 10, 0, 8),
                        child: Text(group.title,
                            style: AppTypography.label.copyWith(
                                fontSize: 12,
                                color: AppColors.textSecondary)),
                      ),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        for (final code in group.codes)
                          _tile(
                            context,
                            code: code,
                            label: code == 'cardio' || code == 'full body'
                                ? bodyPartName(l, code)
                                : (muscleGroups.any((g) => g.codes.contains(code))
                                    ? bodyPartName(l, code)
                                    : equipmentName(l, code)),
                            arabic: arabic,
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.red,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: _counting
                      ? null
                      : () => Navigator.of(context).pop(FilterChoice(_chosen)),
                  child: Text(
                    l.programsFilterShow(_count ?? 0),
                    style: AppTypography.label.copyWith(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: Colors.white),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tile(BuildContext context,
      {required String code, required String label, required bool arabic}) {
    final selected = _chosen == code;
    return GestureDetector(
      onTap: () => _pick(code),
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: 96,
        padding: const EdgeInsets.fromLTRB(6, 8, 6, 8),
        decoration: BoxDecoration(
          color: selected ? const Color(0x1AE6171F) : AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
              color: selected ? AppColors.red : AppColors.hairline,
              width: selected ? 1.4 : 1),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            widget.tile(context, code),
            const SizedBox(height: 6),
            Text(label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: AppTypography.caption.copyWith(
                    fontSize: 10.5,
                    color: selected ? AppColors.red : AppColors.textSecondary)),
          ],
        ),
      ),
    );
  }
}
