import 'package:flutter/material.dart';

import '../routine_presets.dart';

import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../domain/entities/program_summary.dart';
import '../../domain/usecases/browse_programs.dart';
import '../programs_controller.dart';
import '../widgets/program_card.dart';
import '../widgets/program_filter_sheet.dart';

/// The ready-made programs: a filter, then the programs it leaves, in the
/// club's order.
///
/// The filter is one sheet with Level and Equipment in it, built to his
/// reference, and the number on its button is the live total for whatever is
/// selected at that moment.
class ProgramsScreen extends StatefulWidget {
  const ProgramsScreen({
    this.onRoutine,
    super.key,
    this.browse,
    this.programs = const [],
    this.onOpen,
  });

  /// Null without an API, and then the screen shows [programs].
  final BrowsePrograms? browse;

  /// Rows handed straight in, for a capture or a test.
  final List<ProgramSummary> programs;

  final void Function(ProgramSummary program)? onOpen;

  /// A routine tile is a filter over the exercise catalogue, not a screen of
  /// its own, so tapping one hands the preset back to whoever opened this page.
  final void Function(RoutinePreset preset)? onRoutine;

  @override
  State<ProgramsScreen> createState() => _ProgramsScreenState();
}

class _ProgramsScreenState extends State<ProgramsScreen> {
  late final ProgramsController _ctl = ProgramsController(browse: widget.browse)
    ..rows = widget.programs;

  /// Whether the full list is on screen. His layout shows three cards and a
  /// button that opens the rest.
  bool _all = false;

  @override
  void initState() {
    super.initState();
    _ctl.load();
  }

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  Future<void> _openFilter() async {
    final choice = await showModalBottomSheet<ProgramFilterChoice>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ProgramFilterSheet(
        initialLevel: _ctl.level,
        initialEquipment: _ctl.equipment,
        initialGoal: _ctl.goal,
        count: ({String? level, String? equipment, String? goal}) =>
            _ctl.countFor(level: level, equipment: equipment, goal: goal),
      ),
    );
    if (choice == null) return; // dismissed: the list stays as it was
    _ctl.apply(
        level: choice.level,
        equipment: choice.equipment,
        goal: choice.goal);
    await _ctl.load();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: ListenableBuilder(
          listenable: _ctl,
          builder: (context, _) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: () => Navigator.of(context).maybePop(),
                      // The screen reads right to left, so "back" points right.
                      child: const Icon(Icons.arrow_forward,
                          size: 22, color: Colors.white),
                    ),
                    Expanded(
                      child: Center(
                        child: ScriptText(l.programsExplore,
                            style:
                                AppTypography.subtitle.copyWith(fontSize: 13)),
                      ),
                    ),
                    const SizedBox(width: 22),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
                child: ScriptText(l.programsTitle,
                    style: AppTypography.title
                        .copyWith(fontSize: 26, letterSpacing: -0.5),
                    maxLines: 1),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: Row(
                  children: [
                    _filterChip(l),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Row(
                        children: [
                          _groupChip(l.programsLevel, _ctl.level == null
                              ? null
                              : [
                                  l.programLevelBeginner,
                                  l.programLevelIntermediate,
                                  l.programLevelAdvanced
                                ][[
                                  'beginner',
                                  'intermediate',
                                  'advanced'
                                ].indexOf(_ctl.level!)]),
                          const SizedBox(width: 8),
                          _groupChip(l.targetsGoal, _goalLabel(l, _ctl.goal)),
                          const SizedBox(width: 8),
                          _groupChip(l.programsEquipment, _kitLabel(l)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(child: _body(l)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _filterChip(AppLocalizations l) {
    final active = _ctl.hasFilter;
    return GestureDetector(
      onTap: _openFilter,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          color: active ? AppColors.wine : AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border:
              Border.all(color: active ? AppColors.red : AppColors.hairline),
        ),
        child: Row(
          children: [
            ScriptText(l.programsFilter,
                style: AppTypography.label.copyWith(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary),
                maxLines: 1),
            const SizedBox(width: 7),
            const Icon(Icons.tune_rounded,
                size: 15, color: AppColors.textSecondary),
          ],
        ),
      ),
    );
  }

  String? _goalLabel(AppLocalizations l, String? goal) => switch (goal) {
        'build_muscle' => l.goalBuildMuscle,
        'get_in_shape' => l.goalGetFit,
        'general_fitness' => l.goalStayHealthy,
        'lose_weight' => l.goalLoseWeight,
        _ => null,
      };

  String? _kitLabel(AppLocalizations l) => switch (_ctl.equipment) {
        'gym' => l.programKitGym,
        'dumbbell' => l.programKitDumbbell,
        'none' => l.programKitNone,
        _ => null,
      };

  /// One of the three filter words. It shows what that filter is set to, or its
  /// own name when it is not set, and tapping it opens the same sheet the
  /// الفلاتر chip opens.
  Widget _groupChip(String label, String? value) => Expanded(
        child: GestureDetector(
          onTap: _openFilter,
          behavior: HitTestBehavior.opaque,
          child: Container(
            height: 34,
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 6),
            decoration: BoxDecoration(
              color: value == null ? AppColors.surface : AppColors.wine,
              borderRadius: BorderRadius.circular(11),
              border: Border.all(
                  color: value == null ? AppColors.hairline : AppColors.red),
            ),
            child: ScriptText(value ?? label,
                style: AppTypography.label.copyWith(
                    fontSize: 11.5,
                    fontWeight: value == null ? FontWeight.w500 : FontWeight.w700,
                    color: value == null
                        ? AppColors.textSecondary
                        : AppColors.textPrimary),
                maxLines: 1),
          ),
        ),
      );

  Widget _body(AppLocalizations l) {
    if (_ctl.failed) {
      return Center(
        child: ScriptText(l.loadErrorTitle,
            style: AppTypography.bodyText
                .copyWith(color: AppColors.textSecondary)),
      );
    }
    if (_ctl.rows.isEmpty && _ctl.loading) {
      return const Center(
        child: SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(
                strokeWidth: 2.2, color: AppColors.red)),
      );
    }
    final rows = _all ? _ctl.rows : _ctl.rows.take(3).toList();
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      children: [
        if (rows.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: Center(
              child: ScriptText(l.programsEmpty,
                  style: AppTypography.bodyText
                      .copyWith(color: AppColors.textSecondary)),
            ),
          ),
        for (var i = 0; i < rows.length; i++) ...[
          if (i > 0) const SizedBox(height: 10),
          GestureDetector(
            onTap: widget.onOpen == null
                ? null
                : () => widget.onOpen!(rows[i]),
            child: ProgramCard(program: rows[i], first: i == 0),
          ),
        ],
        if (!_all) ...[
          const SizedBox(height: 12),
          _showAllButton(l),
        ],
        const SizedBox(height: 22),
        ScriptText('الروتينات',
            style: AppTypography.title.copyWith(fontSize: 18),
            maxLines: 1),
        const SizedBox(height: 12),
        _routines(),
      ],
    );
  }

  Widget _showAllButton(AppLocalizations l) => GestureDetector(
        key: const ValueKey('show-all-programs'),
        onTap: () => setState(() => _all = true),
        behavior: HitTestBehavior.opaque,
        child: Container(
          height: 44,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.hairline),
          ),
          child: ScriptText('عرض كل البرامج (${_ctl.total})',
              style: AppTypography.label.copyWith(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary),
              maxLines: 1),
        ),
      );

  /// His eight routine tiles, in his order. Each is the closest real filter
  /// over the exercise catalogue; the ones the catalogue cannot answer yet are
  /// marked in the report, not faked here.
  Widget _routines() => GridView.count(
        crossAxisCount: 2,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 2.1,
        children: [
          for (final preset in routinePresets)
            GestureDetector(
              key: ValueKey('routine-${preset.id}'),
              onTap: widget.onRoutine == null
                  ? null
                  : () => widget.onRoutine!(preset),
              behavior: HitTestBehavior.opaque,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.hairline),
                ),
                child: Row(
                  children: [
                    Icon(preset.icon,
                        size: 22, color: AppColors.textSecondary),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ScriptText(preset.label,
                          style: AppTypography.label.copyWith(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary),
                          maxLines: 2),
                    ),
                  ],
                ),
              ),
            ),
        ],
      );


}
