import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/load_states.dart';
import '../../../../core/ui/widgets/primary_button.dart';
import '../../../../core/ui/widgets/screen_header.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../../programs/di/programs_module.dart';
import '../../domain/training_program.dart';
import '../program_view_cubits.dart';
import '../programs_cubit.dart';
import '../widgets/program_plan_card.dart';
import 'new_program_screen.dart';
import 'program_detail_screen.dart';
import 'program_editor_screen.dart';

part 'program_plans_screen_sections.dart';

/// The coach's plans, one card per program.
///
/// A plan is active or it is not: `is_active` is the only status the server
/// keeps, so the chips offer All, Active and Expired and nothing else. Nothing
/// on a card is a number the screen made up — the weeks, the days a week and
/// the clients assigned all come from the program row and its day grid.
///
/// There is no completion ring here. The API returns no per-plan adherence, so
/// a ring would be a figure nobody measured.
class ProgramPlansScreen extends StatefulWidget {
  const ProgramPlansScreen({super.key});

  @override
  State<ProgramPlansScreen> createState() => _ProgramPlansScreenState();
}


class _ProgramPlansScreenState extends State<ProgramPlansScreen> {
  ProgramsCubit? _programs;
  final TextEditingController _search = TextEditingController();
  final ProgramListCubit _list = ProgramListCubit();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_programs != null) return;
    _programs = programsContainer<ProgramsCubit>()..load();
  }

  @override
  void dispose() {
    _search.dispose();
    _programs?.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return BlocBuilder<ProgramListCubit, ProgramListState>(
      bloc: _list,
      builder: (context, list) => _screen(l, list),
    );
  }

  Widget _screen(AppLocalizations l, ProgramListState list) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _header(l, list),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
              child: _searchField(l, list),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: BlocBuilder<ProgramsCubit, ProgramsState>(
                bloc: _programs,
                builder: (context, _) =>
                    _chips(l, _programs?.programs ?? const []),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
              child: PrimaryButton(
                label: l.plansCreate,
                height: 48,
                onPressed: () => _openEditor(context),
                icon: const Icon(Icons.add_rounded,
                    size: 20, color: Colors.white),
              ),
            ),
            Expanded(child: _body(l)),
          ],
        ),
      ),
    );
  }

  // --------------------------------------------------------------- the header

  Widget _sortRow(String label, bool selected) {
    return Row(
      children: [
        Icon(selected ? Icons.check_rounded : null,
            size: 16, color: AppColors.red),
        const SizedBox(width: 8),
        ScriptText(label, style: AppTypography.bodyText.copyWith(fontSize: 13)),
      ],
    );
  }

  // ---------------------------------------------------------------- the search

  // ---------------------------------------------------------------- the chips

  Widget _chips(AppLocalizations l, List<TrainingProgram> all) {
    final active = all.where((p) => p.isActive).length;
    final expired = all.length - active;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _chip(l.plansFilterAll, all.length, ProgramListFilter.all),
          const SizedBox(width: 8),
          _chip(l.plansFilterActive, active, ProgramListFilter.active),
          const SizedBox(width: 8),
          _chip(l.plansFilterExpired, expired, ProgramListFilter.expired),
        ],
      ),
    );
  }

  Widget _chip(String label, int count, ProgramListFilter filter) {
    final selected = _list.state.filter == filter;
    return GestureDetector(
      onTap: () => _list.pickFilter(filter),
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? AppColors.red : AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
              color: selected ? AppColors.red : AppColors.hairlineStrong),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            ScriptText(
              label,
              style: AppTypography.label.copyWith(
                fontSize: 12,
                color: selected ? Colors.white : AppColors.textPrimary,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              '$count',
              style: AppTypography.label.copyWith(
                fontSize: 12,
                color: selected ? Colors.white70 : AppColors.textDim,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ----------------------------------------------------------------- the list

  List<TrainingProgram> _visible(List<TrainingProgram> all) {
    final query = _list.state.query.trim().toLowerCase();
    final rows = [
      for (final program in all)
        if (_matchesFilter(program) && _matchesQuery(program, query)) program,
    ];
    if (_list.state.newestFirst) {
      rows.sort((a, b) {
        final left = a.createdAt;
        final right = b.createdAt;
        if (left == null || right == null) return 0;
        return right.compareTo(left);
      });
    } else {
      rows.sort(
          (a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
    }
    return rows;
  }

  bool _matchesFilter(TrainingProgram program) => switch (_list.state.filter) {
        ProgramListFilter.all => true,
        ProgramListFilter.active => program.isActive,
        ProgramListFilter.expired => !program.isActive,
      };

  bool _matchesQuery(TrainingProgram program, String query) {
    if (query.isEmpty) return true;
    if (program.title.toLowerCase().contains(query)) return true;
    final goal = program.goal;
    return goal != null && goal.toLowerCase().contains(query);
  }

  // ---------------------------------------------------------------- the card

  Widget _planCard(AppLocalizations l, TrainingProgram program) {
    return GestureDetector(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
            builder: (_) => ProgramDetailScreen(programId: program.id)),
      ),
      behavior: HitTestBehavior.opaque,
      child: ProgramPlanCardBody(
        program: program,
        onEdit: () => _openEditor(context, program),
      ),
    );
  }

  Future<void> _openEditor(BuildContext context,
      [TrainingProgram? program]) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => program == null
            ? const NewProgramScreen()
            : ProgramEditorScreen(program: program),
      ),
    );
    await _programs?.load();
  }
}
