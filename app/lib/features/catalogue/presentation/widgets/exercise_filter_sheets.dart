// The two filter sheets, drawn from his own screenshots: his groups, his
// words, his order, and the illustrations cropped out of those screenshots.
//
// Every tile carries the filter it applies. Most muscle tiles filter by the
// catalogue's target muscle; the two the catalogue stores as a body part
// (كارديو, الجسم كامل) filter by that instead. The red button prints the count
// the catalogue answers for the pending choice, and «مسح الفلاتر» drops it.
import 'package:flutter/material.dart';

import '../../../../core/ui/theme/app_colors.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../exercise_terms.dart' show equipmentName;

/// His layout in the app's own colours: his sheet was white, he asked for the
/// same thing in our theme, so the cards are the app's surface and the words
/// are the app's text. Only the little art plates stay white, because that is
/// how his illustrations are drawn.
const Color _sheetBg = AppColors.sheet;
const Color _cardBg = AppColors.surface;
const Color _ink = AppColors.textPrimary;
const Color _muted = AppColors.textSecondary;
const Color _clearBg = AppColors.surfaceRaised;
const Color _hairline = AppColors.hairline;

const String _art = 'assets/exercise_filters/';

/// What a sheet answers: the filter he picked, or a cleared filter.
class FilterChoice {
  const FilterChoice({
    this.bodyPart,
    this.target,
    this.equipment,
    this.label,
    this.cleared = false,
  });

  final String? bodyPart;
  final String? target;
  final String? equipment;

  /// The words on the tile he tapped, so the chip can carry them.
  final String? label;
  final bool cleared;
}

/// One tile: his words, his picture, and the code behind it.
class FilterOption {
  const FilterOption(
    this.label,
    this.asset, {
    this.bodyPart,
    this.target,
    this.equipment,
    this.other = false,
  });

  final String label;
  final String asset;
  final String? bodyPart;
  final String? target;
  final String? equipment;

  /// The «أخرى» tile: it opens the values that are not on the sheet instead of
  /// filtering by itself.
  final bool other;

  String? get code => bodyPart ?? target ?? equipment;
}

/// A heading and the tiles under it.
class FilterGroup {
  const FilterGroup(this.title, this.options);
  final String title;
  final List<FilterOption> options;
}

/// The muscle sheet, top to bottom, in his order.
const List<FilterGroup> muscleGroups = [
  FilterGroup('الجزء العلوي', [
    FilterOption('أسفل الظهر', '${_art}muscle-lower-back.png', target: 'spine'),
    FilterOption('أعلى الظهر', '${_art}muscle-upper-back.png', target: 'upper back'),
    FilterOption('الأكتاف', '${_art}muscle-shoulders.png', bodyPart: 'shoulders'),
    FilterOption('الترابيس', '${_art}muscle-traps.png', target: 'traps'),
    FilterOption('الرقبة', '${_art}muscle-neck.png', bodyPart: 'neck'),
    FilterOption('الساعدان', '${_art}muscle-forearms.png', target: 'forearms'),
    FilterOption('الصدر', '${_art}muscle-chest.png', target: 'pectorals'),
    FilterOption('العضلة ذات الرأسين', '${_art}muscle-biceps.png', target: 'biceps'),
    FilterOption('ترايبسيبس', '${_art}muscle-triceps.png', target: 'triceps'),
    FilterOption('عضلات البطن', '${_art}muscle-abs.png', target: 'abs'),
    FilterOption('لاتس', '${_art}muscle-lats.png', target: 'lats'),
  ]),
  FilterGroup('الجزء السفلي', [
    FilterOption('العضلات المبعدة', '${_art}muscle-abductors.png', target: 'abductors'),
    FilterOption('المقربات', '${_art}muscle-adductors.png', target: 'adductors'),
    FilterOption('أوتار الركبة', '${_art}muscle-hamstrings.png', target: 'hamstrings'),
    FilterOption('عضلات الأرداف', '${_art}muscle-glutes.png', target: 'glutes'),
    FilterOption('عضلات السمانة', '${_art}muscle-calves.png', target: 'calves'),
    FilterOption('عضلات الفخذ الأمامية', '${_art}muscle-quads.png', target: 'quads'),
  ]),
  FilterGroup('أخرى', [
    FilterOption('الجسم كامل', '${_art}muscle-full-body.png', bodyPart: 'full body'),
    FilterOption('كارديو', '${_art}muscle-cardio.png', bodyPart: 'cardio'),
    FilterOption('أخرى', '', other: true),
  ]),
];

/// The equipment sheet, in his order.
const List<FilterGroup> equipmentGroups = [
  FilterGroup('', [
    FilterOption('بدون', '${_art}equipment-bodyweight.png', equipment: 'body weight'),
    FilterOption('بار', '${_art}equipment-barbell.png', equipment: 'barbell'),
    FilterOption('جهاز', '${_art}equipment-machine.png', equipment: 'leverage machine'),
    FilterOption('حبل تعليق', '${_art}equipment-suspension.png', equipment: 'cable'),
    FilterOption('دمبل', '${_art}equipment-dumbbell.png', equipment: 'dumbbell'),
    FilterOption('شريط مقاومة', '${_art}equipment-band.png', equipment: 'band'),
    FilterOption('قرص', '${_art}equipment-plate.png', equipment: 'weighted'),
    FilterOption('كيتل بيل', '${_art}equipment-kettlebell.png', equipment: 'kettlebell'),
    FilterOption('أخرى', '', other: true),
  ]),
];

/// The words for the muscle values that only appear under «أخرى».
const Map<String, String> _otherMuscleLabels = {
  'front delts': 'الكتف الأمامي',
  'rear delts': 'الكتف الخلفي',
  'side delts': 'الكتف الجانبي',
  'obliques': 'العضلات الجانبية',
  'serratus anterior': 'المنشوري',
  'levator scapulae': 'رافعة الكتف',
  'shins': 'أمام الساق',
  'cardiovascular system': 'الجهاز الدوري',
};

/// How many rows a pending filter would return.
typedef FilterCount = Future<int> Function({
  String? bodyPart,
  String? target,
  String? equipment,
});

Set<String> _codesOf(List<FilterGroup> groups) => {
      for (final group in groups)
        for (final option in group.options)
          if (option.code != null) option.code!,
    };

/// His muscle sheet: the groups he drew, and the count on its red button.
Future<FilterChoice?> showMuscleSheet(
  BuildContext context, {
  String? current,
  required FilterCount countFor,
  List<String> otherTargets = const [],
}) {
  final used = _codesOf(muscleGroups);
  final rest = <FilterOption>[
    for (final code in otherTargets)
      if (!used.contains(code))
        FilterOption(_otherMuscleLabels[code] ?? code, '', target: code),
  ];
  return _show(
    context,
    title: 'المجموعة العضلية',
    groups: muscleGroups,
    otherGroup: FilterGroup('بقية العضلات', rest),
    current: current,
    countFor: countFor,
  );
}

/// His equipment sheet: the nine tiles he drew, and the rest under «أخرى».
Future<FilterChoice?> showEquipmentSheet(
  BuildContext context, {
  String? current,
  required FilterCount countFor,
  List<String> otherEquipment = const [],
}) {
  final l = AppLocalizations.of(context);
  final used = _codesOf(equipmentGroups);
  final rest = <FilterOption>[
    for (final code in otherEquipment)
      if (!used.contains(code))
        FilterOption(equipmentName(l, code), '', equipment: code),
  ];
  return _show(
    context,
    title: 'المعدات',
    groups: equipmentGroups,
    otherGroup: FilterGroup('بقية المعدات', rest),
    current: current,
    countFor: countFor,
  );
}

Future<FilterChoice?> _show(
  BuildContext context, {
  required String title,
  required List<FilterGroup> groups,
  required FilterGroup otherGroup,
  required String? current,
  required FilterCount countFor,
}) {
  return showModalBottomSheet<FilterChoice>(
    context: context,
    backgroundColor: _sheetBg,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
    builder: (context) => _SheetBody(
      title: title,
      groups: groups,
      otherGroup: otherGroup,
      current: current,
      countFor: countFor,
    ),
  );
}

class _SheetBody extends StatefulWidget {
  const _SheetBody({
    required this.title,
    required this.groups,
    required this.otherGroup,
    required this.current,
    required this.countFor,
  });

  final String title;
  final List<FilterGroup> groups;
  final FilterGroup otherGroup;
  final String? current;
  final FilterCount countFor;

  @override
  State<_SheetBody> createState() => _SheetBodyState();
}

class _SheetBodyState extends State<_SheetBody> {
  String? _chosen;
  String? _label;
  bool _other = false;
  int? _count;
  bool _counting = true;

  @override
  void initState() {
    super.initState();
    _chosen = widget.current;
    _refresh();
  }

  List<FilterOption> get _allOptions => [
        for (final group in widget.groups) ...group.options,
        ...widget.otherGroup.options,
      ];

  FilterOption? get _chosenOption {
    for (final option in _allOptions) {
      if (option.code != null && option.code == _chosen) return option;
    }
    return null;
  }

  Future<void> _refresh() async {
    setState(() => _counting = true);
    final option = _chosenOption;
    final n = await widget.countFor(
      bodyPart: option?.bodyPart,
      target: option?.target,
      equipment: option?.equipment,
    );
    if (!mounted) return;
    setState(() {
      _count = n;
      _counting = false;
    });
  }

  void _pick(FilterOption option) {
    if (option.other) {
      setState(() {
        _other = true;
        _chosen = null;
        _label = null;
      });
      _refresh();
      return;
    }
    setState(() {
      final same = _chosen == option.code;
      _chosen = same ? null : option.code;
      _label = same ? null : option.label;
    });
    _refresh();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final groups = _other ? [widget.otherGroup] : widget.groups;
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.88),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                  color: const Color(0x33FFFFFF),
                  borderRadius: BorderRadius.circular(2)),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
              child: Row(
                children: [
                  const SizedBox(width: 34),
                  Expanded(
                    child: Center(
                      child: Text(
                        _other ? widget.otherGroup.title : widget.title,
                        style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: _ink),
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 34,
                    child: _other
                        ? GestureDetector(
                            onTap: () => setState(() => _other = false),
                            behavior: HitTestBehavior.opaque,
                            child: const Icon(Icons.arrow_back_ios_new_rounded,
                                size: 16, color: _muted),
                          )
                        : null,
                  ),
                ],
              ),
            ),
            Flexible(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
                children: [
                  for (final group in groups) ...[
                    if (group.title.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(0, 12, 0, 8),
                        child: Text(group.title,
                            style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: _muted)),
                      ),
                    _grid(group),
                  ],
                ],
              ),
            ),
            _bottomBar(l),
          ],
        ),
      ),
    );
  }

  Widget _grid(FilterGroup group) => GridView.count(
        crossAxisCount: 2,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        padding: EdgeInsets.zero,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 2.45,
        children: [for (final option in group.options) _tile(option)],
      );

  Widget _tile(FilterOption option) {
    final selected = option.code != null && _chosen == option.code;
    return GestureDetector(
      key: ValueKey('filter-tile-${option.code ?? option.label}'),
      onTap: () => _pick(option),
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: _cardBg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
              color: selected ? AppColors.red : _hairline,
              width: selected ? 1.6 : 1),
        ),
        child: Row(
          children: [
            _art(option),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                option.label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.right,
                style: TextStyle(
                  fontSize: 13,
                  height: 1.25,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected ? AppColors.red : _ink,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _art(FilterOption option) {
    if (option.asset.isEmpty) {
      return const SizedBox(
        width: 48,
        height: 48,
        child: Icon(Icons.more_horiz_rounded, size: 26, color: _muted),
      );
    }
    return Container(
      width: 48,
      height: 48,
      decoration: const BoxDecoration(
          color: Colors.white, shape: BoxShape.circle),
      clipBehavior: Clip.antiAlias,
      padding: const EdgeInsets.all(3),
      child: Image.asset(
        option.asset,
        fit: BoxFit.contain,
        filterQuality: FilterQuality.medium,
      ),
    );
  }

  Widget _bottomBar(AppLocalizations l) => Container(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
        decoration: const BoxDecoration(
          color: _sheetBg,
          border: Border(top: BorderSide(color: _hairline)),
        ),
        child: Row(
          children: [
            Expanded(
              child: GestureDetector(
                key: const ValueKey('filter-clear'),
                onTap: () => Navigator.of(context)
                    .pop(const FilterChoice(cleared: true)),
                behavior: HitTestBehavior.opaque,
                child: Container(
                  height: 48,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                      color: _clearBg,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: _hairline)),
                  child: Text(l.programsFilterClear,
                      style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: _ink)),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: GestureDetector(
                key: const ValueKey('filter-count'),
                onTap: _counting
                    ? null
                    : () => Navigator.of(context).pop(FilterChoice(
                          bodyPart: _chosenOption?.bodyPart,
                          target: _chosenOption?.target,
                          equipment: _chosenOption?.equipment,
                          label: _label,
                        )),
                behavior: HitTestBehavior.opaque,
                child: Container(
                  height: 48,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                      color: AppColors.red,
                      borderRadius: BorderRadius.circular(14)),
                  child: Text(
                    l.programsFilterShow(_count ?? 0),
                    style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: Colors.white),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
}
