import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/load_states.dart';
import '../../../../core/ui/widgets/primary_button.dart';
import '../../../../core/ui/widgets/screen_header.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../../programs/di/programs_module.dart';
import '../../../sessions/presentation/widgets/assign_sheet.dart';
import '../../domain/training_program.dart';
import '../programs_cubit.dart';
import 'new_program_screen.dart';
import 'program_detail_screen.dart';
import 'program_editor_screen.dart';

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

enum _PlanFilter { all, active, expired }

class _ProgramPlansScreenState extends State<ProgramPlansScreen> {
  ProgramsCubit? _programs;
  final TextEditingController _search = TextEditingController();
  _PlanFilter _filter = _PlanFilter.all;
  bool _newestFirst = true;
  String _query = '';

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
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _header(l),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
              child: _searchField(l),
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

  Widget _header(AppLocalizations l) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 6, 14, 0),
      child: Row(
        children: [
          BackChevron(onTap: () => Navigator.of(context).maybePop()),
          const SizedBox(width: 6),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                ScriptText(
                  l.plansTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style:
                      AppTypography.title.copyWith(fontSize: 19, height: 1.15),
                ),
                const SizedBox(height: 3),
                ScriptText(
                  l.plansSubtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.caption
                      .copyWith(fontSize: 11, color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
          PopupMenuButton<bool>(
            tooltip: l.plansSortTooltip,
            color: AppColors.surfaceAlt,
            icon: const Icon(Icons.tune_rounded,
                size: 21, color: AppColors.textPrimary),
            onSelected: (newest) => setState(() => _newestFirst = newest),
            itemBuilder: (context) => [
              PopupMenuItem<bool>(
                value: true,
                child: _sortRow(l.plansSortNewest, _newestFirst),
              ),
              PopupMenuItem<bool>(
                value: false,
                child: _sortRow(l.plansSortName, !_newestFirst),
              ),
            ],
          ),
        ],
      ),
    );
  }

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

  Widget _searchField(AppLocalizations l) {
    return Container(
      height: 46,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: AppColors.field,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.hairline),
      ),
      child: Row(
        children: [
          const Icon(Icons.search_rounded,
              size: 20, color: AppColors.textSecondary),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: _search,
              onChanged: (value) => setState(() => _query = value),
              textInputAction: TextInputAction.search,
              style: AppTypography.bodyText.copyWith(fontSize: 13.5),
              decoration: InputDecoration(
                isDense: true,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                filled: false,
                hintText: l.plansSearchHint,
                hintStyle: AppTypography.bodyText
                    .copyWith(fontSize: 13.5, color: AppColors.placeholder),
              ),
            ),
          ),
          if (_query.isNotEmpty)
            GestureDetector(
              onTap: () {
                _search.clear();
                setState(() => _query = '');
              },
              child: const Icon(Icons.close_rounded,
                  size: 17, color: AppColors.textSecondary),
            ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------- the chips

  Widget _chips(AppLocalizations l, List<TrainingProgram> all) {
    final active = all.where((p) => p.isActive).length;
    final expired = all.length - active;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _chip(l.plansFilterAll, all.length, _PlanFilter.all),
          const SizedBox(width: 8),
          _chip(l.plansFilterActive, active, _PlanFilter.active),
          const SizedBox(width: 8),
          _chip(l.plansFilterExpired, expired, _PlanFilter.expired),
        ],
      ),
    );
  }

  Widget _chip(String label, int count, _PlanFilter filter) {
    final selected = _filter == filter;
    return GestureDetector(
      onTap: () => setState(() => _filter = filter),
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

  Widget _body(AppLocalizations l) {
    final controller = _programs;
    if (controller == null) return const SizedBox.shrink();
    return BlocBuilder<ProgramsCubit, ProgramsState>(
      bloc: controller,
      builder: (context, _) {
        if (controller.hasFailed) {
          return Center(
            child: LoadErrorState(
              title: l.loadErrorTitle,
              message: l.loadErrorBody,
              retryLabel: l.retry,
              onRetry: controller.busy ? null : controller.load,
            ),
          );
        }
        if (controller.busy && controller.programs.isEmpty) {
          return const Center(
            child: SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(
                  strokeWidth: 2, color: AppColors.red),
            ),
          );
        }
        if (controller.programs.isEmpty) {
          return Center(
            child: EmptyState(
              icon: Icons.fitness_center_rounded,
              title: l.plansEmptyTitle,
              body: l.plansEmptyBody,
              action: PrimaryButton(
                label: l.plansCreate,
                expanded: false,
                height: 44,
                onPressed: () => _openEditor(context),
              ),
            ),
          );
        }
        final visible = _visible(controller.programs);
        if (visible.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: ScriptText(
                l.plansNoMatch,
                textAlign: TextAlign.center,
                style: AppTypography.subtitle
                    .copyWith(fontSize: 13, color: AppColors.textDim),
              ),
            ),
          );
        }
        return RefreshIndicator(
          color: AppColors.red,
          backgroundColor: AppColors.surface,
          onRefresh: controller.load,
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            itemCount: visible.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (context, index) => _planCard(l, visible[index]),
          ),
        );
      },
    );
  }

  List<TrainingProgram> _visible(List<TrainingProgram> all) {
    final query = _query.trim().toLowerCase();
    final rows = [
      for (final program in all)
        if (_matchesFilter(program) && _matchesQuery(program, query)) program,
    ];
    if (_newestFirst) {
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

  bool _matchesFilter(TrainingProgram program) => switch (_filter) {
        _PlanFilter.all => true,
        _PlanFilter.active => program.isActive,
        _PlanFilter.expired => !program.isActive,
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
      child: _planCardBody(l, program),
    );
  }

  Widget _planCardBody(AppLocalizations l, TrainingProgram program) {
    // The picture is a panel down the card's left edge, not a thumbnail sitting
    // inside the padding: it runs the full height of the card, touches the
    // border, and the card's own radius rounds it.
    return IntrinsicHeight(
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.hairline),
        ),
        clipBehavior: Clip.antiAlias,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _artwork(program, l),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ScriptText(
                      program.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.title.copyWith(fontSize: 15, height: 1.25),
                    ),
                    if ((program.goal ?? '').trim().isNotEmpty) ...[
                      const SizedBox(height: 5),
                      ScriptText(
                        program.goal!,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.caption.copyWith(
                          fontSize: 11.5,
                          height: 1.35,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),
                    _meta(l.plansWeeks(program.weeks), Icons.calendar_today_rounded),
                    const SizedBox(height: 6),
                    _meta(l.plansDaysPerWeek(program.daysPerWeek), Icons.fitness_center_rounded),
                    const SizedBox(height: 6),
                    _meta(l.plansAssignedTo(program.assignedClients), Icons.groups_2_outlined),
                  ],
                ),
              ),
            ),
            _menu(l, program),
          ],
        ),
      ),
    );
  }

  Widget _artwork(TrainingProgram program, AppLocalizations l) {
    final artwork = _artworkFor(program);
    return SizedBox(
      width: 104,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(artwork, fit: BoxFit.cover),
          PositionedDirectional(start: 6, top: 6, child: _statusPill(l, program.isActive)),
        ],
      ),
    );
  }

  /// A program carries no picture of its own, so the card borrows one of the
  /// app's own gym photographs, chosen from the program's id so it stays put.
  String _artworkFor(TrainingProgram program) {
    const artwork = <String>[
      'assets/images/gym_bg.jpg',
      'assets/images/coach_hero.jpg',
      'assets/images/coach_card.jpg',
      'assets/images/coach_bg.png',
    ];
    return artwork[program.id.hashCode.abs() % artwork.length];
  }

  Widget _statusPill(AppLocalizations l, bool isActive) {
    final color = isActive ? AppColors.greenBright : AppColors.textSecondary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3.5),
      decoration: BoxDecoration(
        color: AppColors.background.withValues(alpha: 0.82),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(isActive ? Icons.check_circle_rounded : Icons.block_rounded,
              size: 11, color: color),
          const SizedBox(width: 4),
          Text(
            isActive ? l.plansFilterActive : l.plansFilterExpired,
            style: AppTypography.label.copyWith(fontSize: 9.5, color: color),
          ),
        ],
      ),
    );
  }

  Widget _meta(String text, IconData icon) {
    return Row(
      children: [
        Icon(icon, size: 13, color: AppColors.textDim),
        const SizedBox(width: 7),
        Expanded(
          child: ScriptText(
            text,
            maxLines: 2,
            style: AppTypography.caption
                .copyWith(fontSize: 11.5, color: AppColors.textSecondary),
          ),
        ),
      ],
    );
  }

  Widget _menu(AppLocalizations l, TrainingProgram program) {
    return PopupMenuButton<String>(
      tooltip: '',
      color: AppColors.surfaceAlt,
      padding: EdgeInsets.zero,
      icon: const Padding(
        padding: EdgeInsets.only(top: 2),
        child: Icon(Icons.more_vert_rounded,
            size: 19, color: AppColors.textSecondary),
      ),
      onSelected: (value) {
        if (value == 'edit') _openEditor(context, program);
        if (value == 'assign') AssignSheet.show(context);
      },
      itemBuilder: (context) => [
        PopupMenuItem<String>(
          value: 'edit',
          child: ScriptText(l.plansEdit,
              style: AppTypography.bodyText.copyWith(fontSize: 13)),
        ),
        PopupMenuItem<String>(
          value: 'assign',
          child: ScriptText(l.plansAssign,
              style: AppTypography.bodyText.copyWith(fontSize: 13)),
        ),
      ],
    );
  }

  /// A new program is written on the one-page builder; an existing one opens
  /// in the editor. Both return here and the list re-reads the server, so the
  /// card that appears is the row the API saved.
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
