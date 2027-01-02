import 'package:flutter/material.dart';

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

  @override
  State<ProgramsScreen> createState() => _ProgramsScreenState();
}

class _ProgramsScreenState extends State<ProgramsScreen> {
  late final ProgramsController _ctl = ProgramsController(browse: widget.browse)
    ..rows = widget.programs;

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
                child: Row(children: [_filterChip(l)]),
              ),
              Expanded(child: _list(l)),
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

  Widget _list(AppLocalizations l) {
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
    if (_ctl.rows.isEmpty) {
      return Center(
        child: ScriptText(l.programsEmpty,
            style: AppTypography.bodyText
                .copyWith(color: AppColors.textSecondary)),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      itemCount: _ctl.rows.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, i) {
        final program = _ctl.rows[i];
        return GestureDetector(
          onTap: widget.onOpen == null ? null : () => widget.onOpen!(program),
          child: ProgramCard(program: program, first: i == 0),
        );
      },
    );
  }
}
