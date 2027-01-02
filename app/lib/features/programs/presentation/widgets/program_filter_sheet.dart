import 'package:flutter/material.dart';

import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../l10n/generated/app_localizations.dart';
import 'program_filter_icons.dart';

/// What the sheet hands back. Nulls mean "no filter".
class ProgramFilterChoice {
  const ProgramFilterChoice({this.level, this.equipment, this.goal});
  final String? level;
  final String? equipment;
  final String? goal;
}

/// The programs filter, built to his reference: Level, then Goal, then
/// Equipment. The goal tiles are the app's own four goal words, the same ones
/// the questionnaire stores, and every visible program carries one.
///
/// The number on the button is the live total for the selection the sheet is
/// holding, so it changes as he taps, before anything is applied.
class ProgramFilterSheet extends StatefulWidget {
  const ProgramFilterSheet({
    super.key,
    this.initialLevel,
    this.initialEquipment,
    this.initialGoal,
    required this.count,
  });

  final String? initialLevel;
  final String? initialEquipment;
  final String? initialGoal;

  /// The number of programs a selection would leave.
  final Future<int> Function({String? level, String? equipment, String? goal})
      count;

  @override
  State<ProgramFilterSheet> createState() => _ProgramFilterSheetState();
}

class _ProgramFilterSheetState extends State<ProgramFilterSheet> {
  static const _levels = ['beginner', 'intermediate', 'advanced'];
  static const _goals = [
    'build_muscle',
    'get_in_shape',
    'general_fitness',
    'lose_weight',
  ];

  late String? _level = widget.initialLevel;
  late String? _equipment = widget.initialEquipment;
  late String? _goal = widget.initialGoal;
  int? _count;

  @override
  void initState() {
    super.initState();
    _refreshCount();
  }

  Future<void> _refreshCount() async {
    final n =
        await widget.count(level: _level, equipment: _equipment, goal: _goal);
    if (!mounted) return;
    setState(() => _count = n);
  }

  void _toggleLevel(String value) {
    setState(() => _level = _level == value ? null : value);
    _refreshCount();
  }

  void _toggleKit(String value) {
    setState(() => _equipment = _equipment == value ? null : value);
    _refreshCount();
  }

  void _toggleGoal(String value) {
    setState(() => _goal = _goal == value ? null : value);
    _refreshCount();
  }

  void _clear() {
    setState(() {
      _level = null;
      _equipment = null;
      _goal = null;
    });
    _refreshCount();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Directionality(
      textDirection: Directionality.of(context),
      child: SizedBox(
        height: 659.3,
        child: Container(
          decoration: const BoxDecoration(
            color: _sheetBg,
            borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
          ),
          child: Stack(
            children: [
              Positioned(
                top: 5.7,
                left: 0,
                right: 0,
                child: Center(
                  child: Container(
                    width: 47,
                    height: 3.3,
                    decoration: BoxDecoration(
                        color: _handle, borderRadius: BorderRadius.circular(2)),
                  ),
                ),
              ),
              Positioned(
                top: 24.5,
                left: 0,
                right: 0,
                child: Text(
                  l.programsFilter,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 13.5,
                      height: 1.0,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary),
                ),
              ),
              const Positioned(
                  top: _divider1, left: 0, right: 0, child: _Divider()),
              _section(
                divider: _divider1,
                header: l.programsLevel,
                tiles: [
                  for (var i = 0; i < _levels.length; i++)
                    _tile(
                      selected: _level == _levels[i],
                      onTap: () => _toggleLevel(_levels[i]),
                      icon: LevelBars(filled: i + 1),
                      label: [
                        l.programLevelBeginner,
                        l.programLevelIntermediate,
                        l.programLevelAdvanced
                      ][i],
                    ),
                ],
              ),
              const Positioned(
                  top: _divider1 + _sectionH,
                  left: 0,
                  right: 0,
                  child: _Divider()),
              _section(
                divider: _divider1 + _sectionH,
                header: l.targetsGoal,
                tiles: [
                  for (final goal in _goals)
                    _tile(
                      selected: _goal == goal,
                      onTap: () => _toggleGoal(goal),
                      icon: GoalIcon(goal),
                      label: [
                        l.goalBuildMuscle,
                        l.goalGetFit,
                        l.goalStayHealthy,
                        l.goalLoseWeight,
                      ][_goals.indexOf(goal)],
                      width: _goalTileW,
                    ),
                ],
              ),
              const Positioned(
                  top: _divider1 + _sectionH * 2,
                  left: 0,
                  right: 0,
                  child: _Divider()),
              _section(
                divider: _divider1 + _sectionH * 2,
                header: l.programsEquipment,
                tiles: [
                  _tile(
                    selected: _equipment == 'gym',
                    onTap: () => _toggleKit('gym'),
                    icon: const KitIcon('gym'),
                    label: l.programKitGym,
                  ),
                  _tile(
                    selected: _equipment == 'dumbbell',
                    onTap: () => _toggleKit('dumbbell'),
                    icon: const KitIcon('dumbbell'),
                    label: l.programKitDumbbell,
                  ),
                  _tile(
                    selected: _equipment == 'none',
                    onTap: () => _toggleKit('none'),
                    icon: const KitIcon('none'),
                    label: l.programKitNone,
                  ),
                ],
              ),
              Positioned(
                top: _divider1 + _sectionH * 3 - 15.3 + 47.7,
                left: 17.7,
                right: 17.7,
                child: Row(
                  children: [
                    _button(
                      label: l.programsFilterClear,
                      background: _grayBtn,
                      foreground: AppColors.textPrimary,
                      onTap: _clear,
                    ),
                    const SizedBox(width: 21.4),
                    _button(
                      label: l.programsFilterShow(_count ?? 0),
                      background: AppColors.red,
                      foreground: Colors.white,
                      onTap: () => Navigator.of(context).pop(
                          ProgramFilterChoice(
                              level: _level,
                              equipment: _equipment,
                              goal: _goal)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _section(
          {required double divider,
          required String header,
          required List<Widget> tiles}) =>
      Positioned(
        top: divider + 17.5,
        left: _pageMargin,
        right: _pageMargin,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                header,
                style: AppTypography.label.copyWith(
                    fontSize: 14,
                    height: 1.0,
                    letterSpacing: -0.2,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textPrimary),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                for (var i = 0; i < tiles.length; i++) ...[
                  if (i > 0) const SizedBox(width: _gap),
                  tiles[i],
                ],
              ],
            ),
          ],
        ),
      );

  Widget _tile({
    required bool selected,
    required VoidCallback onTap,
    required Widget icon,
    required String label,
    double width = _tileW,
  }) =>
      GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          width: width,
          height: _tileH,
          decoration: BoxDecoration(
            color: _tileBg,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
                color: selected ? AppColors.red : AppColors.hairline,
                width: selected ? 2 : 1),
          ),
          child: Stack(
            children: [
              Positioned(
                  top: 17.7, left: 0, right: 0, child: Center(child: icon)),
              Positioned(
                top: 72.6,
                left: 0,
                right: 0,
                child: Text(label,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 10.8,
                        height: 1.0,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textPrimary)),
              ),
            ],
          ),
        ),
      );

  Widget _button({
    required String label,
    required Color background,
    required Color foreground,
    required VoidCallback onTap,
  }) =>
      Expanded(
        child: GestureDetector(
          onTap: onTap,
          behavior: HitTestBehavior.opaque,
          child: Container(
            height: 36.7,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: background,
              borderRadius: BorderRadius.circular(11),
              // The secondary button is the same dark as the sheet under it;
              // a hairline is what makes it read as a button at all.
              border: Border.all(
                  color: foreground == Colors.white
                      ? Colors.transparent
                      : AppColors.hairline),
            ),
            child: Text(label,
                style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 14.5,
                    height: 1.0,
                    fontWeight: FontWeight.w600,
                    color: foreground)),
          ),
        ),
      );
}

class _Divider extends StatelessWidget {
  const _Divider();
  @override
  Widget build(BuildContext context) =>
      Container(height: 0.7, color: _dividerColor);
}

const Color _sheetBg = AppColors.sheet;
const Color _tileBg = AppColors.surface;
const Color _dividerColor = AppColors.hairline;
const Color _grayBtn = AppColors.surfaceDeep;
const Color _handle = Color(0x33FFFFFF);
const double _divider1 = 58.3;
const double _sectionH = 167.3;
const double _tileH = 101.7;
const double _tileW = 104.7;
const double _gap = 7.9;

/// Four goal tiles share the row the three level tiles use, so each is a little
/// narrower: (324 - three gaps) / 4.
const double _goalTileW = 75.1;
const double _pageMargin = 15;
