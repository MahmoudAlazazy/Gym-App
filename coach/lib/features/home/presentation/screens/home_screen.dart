import 'package:flutter/material.dart';

import '../../../../core/di/app_scope.dart';
import '../../../../core/i18n/count_label.dart';
import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/coach_header.dart';
import '../../../../core/ui/widgets/load_states.dart';
import '../../../../core/ui/widgets/row_chevron.dart';
import '../../../../core/ui/widgets/screen_header.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../../../core/ui/widgets/stat_tile.dart';
import '../../../../core/utils/date_labels.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../../auth/presentation/session_controller.dart';
import '../../../clients/presentation/screens/client_detail_screen.dart';
import '../../../form_checks/presentation/screens/form_checks_screen.dart';
import '../../../meals/presentation/screens/meal_editor_screen.dart';
import '../../../programs/presentation/screens/program_editor_screen.dart';
import '../../../programs/presentation/screens/programs_screen.dart';
import '../../../sessions/domain/coach_session.dart';
import '../../../sessions/presentation/widgets/assign_sheet.dart';
import '../home_controller.dart';

/// The coach's dashboard: his numbers, his day, and the shortcuts he uses most.
///
/// Every number is counted from the database on each load. With nothing
/// connected the badge says DEMO, and with no clients the numbers are honestly
/// zero rather than a filled-in sample.
class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    this.controller,
    this.session,
    this.demo = false,
    this.onOpenChat,
  });

  final HomeController? controller;
  final SessionController? session;
  final bool demo;
  final VoidCallback? onOpenChat;

  @override
  Widget build(BuildContext context) {
    final controller = this.controller;
    if (controller == null) return _body(context, null);
    return AnimatedBuilder(animation: controller, builder: (_, __) => _body(context, controller));
  }

  Widget _body(BuildContext context, HomeController? controller) {
    final l = AppLocalizations.of(context);
    final profile = session?.profile;
    final name = profile?.displayName ?? '';
    final busy = controller?.busy ?? false;
    final failed = controller?.hasFailed ?? false;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.red,
          backgroundColor: AppColors.surface,
          onRefresh: () async => controller?.load(),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 24),
            children: [
              CoachHeader(
                eyebrow: l.homeGreeting(
                    name.isEmpty ? l.coachRole : '\u2068$name\u2069'),
                title: l.homeTitle,
                avatarName: name.isEmpty ? null : name,
                avatarUrl: profile?.avatarUrl,
                demo: demo,
              ),
              const SizedBox(height: 20),
              if (failed)
                LoadErrorState(
                  title: l.loadErrorTitle,
                  message: l.loadErrorBody,
                  retryLabel: l.retry,
                  onRetry: busy ? null : () => controller?.load(),
                )
              else ...[
                _stats(context, l, controller),
                const SizedBox(height: 12),
                _formChecksCard(context, l, controller),
                const SizedBox(height: 22),
                SectionTitle(text: l.todaySessions),
                const SizedBox(height: 12),
                _todayList(context, l, controller),
                const SizedBox(height: 22),
                SectionTitle(text: l.quickActions),
                const SizedBox(height: 12),
                _shortcuts(context, l),
                const SizedBox(height: 12),
                _libraryCard(context, l),
                if (controller?.next != null) ...[
                  const SizedBox(height: 22),
                  SectionTitle(text: l.nextUp),
                  const SizedBox(height: 12),
                  _nextCard(context, l, controller!.next!),
                ],
                if (demo) ...[
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      const Icon(Icons.info_outline, size: 14, color: AppColors.textDim),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ScriptText(l.demoNote,
                            style: AppTypography.caption.copyWith(
                                fontSize: 10.5, height: 1.5, color: AppColors.textDim)),
                      ),
                    ],
                  ),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _stats(BuildContext context, AppLocalizations l, HomeController? controller) {
    // A read that failed is not an empty account: four zeros would tell him he
    // has no clients and no sessions when the app simply did not reach the
    // server. Say which one it is, and offer the one action that can fix it.
    if (controller?.hasFailed ?? false) {
      return LoadErrorState(
        title: l.loadErrorTitle,
        message: l.loadErrorBody,
        retryLabel: l.retry,
        onRetry: controller!.busy ? null : controller.load,
      );
    }
    Widget tile(String value, String label, IconData icon, bool accent) => Expanded(
          child: StatTile(value: value, label: label, icon: icon, accent: accent),
        );
    return Column(
      children: [
        Row(
          children: [
            tile('${controller?.activeClients ?? 0}',
                CountLabel.clients(l, controller?.activeClients ?? 0),
                Icons.people_outline_rounded, true),
            const SizedBox(width: 10),
            tile('${controller?.sessionsToday ?? 0}',
                CountLabel.sessionsToday(l, controller?.sessionsToday ?? 0),
                Icons.fitness_center_rounded, false),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            tile('${controller?.unreadMessages ?? 0}',
                CountLabel.newMessages(l, controller?.unreadMessages ?? 0),
                Icons.mark_chat_unread_outlined, false),
            const SizedBox(width: 10),
            tile('${controller?.mealsInLibrary ?? 0}',
                CountLabel.mealsInLibrary(l, controller?.mealsInLibrary ?? 0),
                Icons.restaurant_menu_rounded, false),
          ],
        ),
      ],
    );
  }

  Widget _todayList(BuildContext context, AppLocalizations l, HomeController? controller) {
    final today = controller?.today ?? const <Assignment>[];
    if (today.isEmpty) {
      return _emptyCard(l.todayEmpty);
    }
    return Column(
      children: [
        for (var i = 0; i < today.length; i++) ...[
          if (i > 0) const SizedBox(height: 10),
          _sessionRow(context, l, today[i]),
        ],
      ],
    );
  }

  Widget _sessionRow(BuildContext context, AppLocalizations l, Assignment assignment) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () async {
        await Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => ClientDetailScreen(clientId: assignment.clientId),
          ),
        );
        // Assigning a session from that screen changes today's count and the
        // next session: the dashboard reads them again instead of going stale.
        await controller?.load();
      },
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.hairline),
        ),
        child: Row(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ScriptText(DateLabels.time(assignment.scheduledFor),
                    style: AppTypography.stat.copyWith(fontSize: 17)),
                const SizedBox(height: 2),
                ScriptText(l.today, style: AppTypography.caption.copyWith(fontSize: 10)),
              ],
            ),
            const SizedBox(width: 14),
            Container(width: 2, height: 34, color: AppColors.red),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ScriptText(
                    assignment.clientName.isEmpty ? l.clientNoName : assignment.clientName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.title.copyWith(fontSize: 15),
                  ),
                  const SizedBox(height: 3),
                  ScriptText(
                    assignment.titleIn(l.localeName.startsWith('ar')).isEmpty
                        ? l.noProgramYet
                        : assignment.titleIn(l.localeName.startsWith('ar')),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.subtitle.copyWith(fontSize: 12),
                  ),
                ],
              ),
            ),
            const RowChevron(),
          ],
        ),
      ),
    );
  }

  Widget _shortcuts(BuildContext context, AppLocalizations l) {
    final scope = AppScope.of(context);
    final items = <({String label, IconData icon, VoidCallback action})>[
      (
        label: l.quickAssign,
        icon: Icons.assignment_turned_in_outlined,
        // The sheet puts a session on a client's calendar, which is exactly
        // what today's count and the next session are: reload on the way back.
        action: () async {
          await AssignSheet.show(context);
          await controller?.load();
        },
      ),
      (
        label: l.quickProgram,
        icon: Icons.calendar_view_week_outlined,
        action: () async {
          await Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const ProgramEditorScreen()),
          );
          await controller?.load();
        },
      ),
      (
        label: l.quickMeal,
        icon: Icons.add_a_photo_outlined,
        action: () async {
          await Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => MealEditorScreen(repository: scope.meals)),
          );
          await controller?.load();
        },
      ),
      (
        label: l.quickChat,
        icon: Icons.forum_outlined,
        action: onOpenChat ?? () {},
      ),
    ];
    return Row(
      children: [
        for (var i = 0; i < items.length; i++) ...[
          if (i > 0) const SizedBox(width: 9),
          Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: items[i].action,
              child: Container(
                padding: const EdgeInsets.fromLTRB(8, 12, 8, 12),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.hairline),
                ),
                child: Column(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: const Color(0x1AE6171F),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(items[i].icon, size: 19, color: AppColors.red),
                    ),
                    const SizedBox(height: 9),
                    ScriptText(
                      items[i].label,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      style: AppTypography.caption.copyWith(fontSize: 10.5, height: 1.35),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  /// The clips waiting on him. The client app promises the coach looks at the
  /// form and answers, so the count has a door next to it instead of sitting
  /// there as a number he cannot act on.
  Widget _formChecksCard(BuildContext context, AppLocalizations l, HomeController? controller) {
    final waiting = controller?.formChecksWaiting ?? 0;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () async {
        await Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const FormChecksScreen()),
        );
        await controller?.load();
      },
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 13, 14, 13),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: waiting > 0 ? AppColors.redDeep : AppColors.hairline),
        ),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: const Color(0x1AE6171F),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.videocam_outlined, size: 18, color: AppColors.red),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ScriptText(l.formChecksTitle,
                      style: AppTypography.title.copyWith(fontSize: 14.5)),
                  const SizedBox(height: 3),
                  ScriptText(
                    waiting == 0 ? l.formChecksNoneWaiting : l.formChecksWaitingCount(waiting),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.caption.copyWith(
                      fontSize: 11,
                      color: waiting == 0 ? AppColors.textSecondary : AppColors.red,
                    ),
                  ),
                ],
              ),
            ),
            const RowChevron(),
          ],
        ),
      ),
    );
  }

  Widget _libraryCard(BuildContext context, AppLocalizations l) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () async {
        await Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const ProgramsScreen()),
        );
        await controller?.load();
      },
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 13, 14, 13),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.hairline),
        ),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: const Color(0x1AE6171F),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.library_books_outlined, size: 18, color: AppColors.red),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ScriptText(l.libraryCardTitle,
                      style: AppTypography.title.copyWith(fontSize: 14.5)),
                  const SizedBox(height: 3),
                  ScriptText(l.libraryCardBody,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.caption.copyWith(fontSize: 11)),
                ],
              ),
            ),
            const RowChevron(),
          ],
        ),
      ),
    );
  }

  Widget _nextCard(BuildContext context, AppLocalizations l, Assignment next) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 15),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
          colors: [Color(0xFF1B0C0E), AppColors.surface],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0x55E6171F)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ScriptText(
                  next.titleIn(l.localeName.startsWith('ar')).isEmpty
                      ? l.noProgramYet
                      : next.titleIn(l.localeName.startsWith('ar')),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.title.copyWith(fontSize: 16),
                ),
                const SizedBox(height: 5),
                ScriptText(
                  '${next.clientName.isEmpty ? l.clientNoName : next.clientName} · '
                  '${DateLabels.day(l, next.scheduledFor)}',
                  style: AppTypography.subtitle.copyWith(fontSize: 12),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.red,
              borderRadius: BorderRadius.circular(12),
            ),
            child: ScriptText(DateLabels.time(next.scheduledFor),
                style: AppTypography.label
                    .copyWith(fontSize: 12.5, fontWeight: FontWeight.w700, color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Widget _emptyCard(String message) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.hairline),
      ),
      child: Row(
        children: [
          const Icon(Icons.event_available_outlined, size: 18, color: AppColors.textDim),
          const SizedBox(width: 10),
          Expanded(
            child: ScriptText(message,
                style: AppTypography.subtitle.copyWith(fontSize: 12.5, height: 1.45)),
          ),
        ],
      ),
    );
  }
}
