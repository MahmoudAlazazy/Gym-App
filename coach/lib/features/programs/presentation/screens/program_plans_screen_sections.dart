part of 'program_plans_screen.dart';

extension _ProgramPlansScreenStateSections on _ProgramPlansScreenState {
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
}
