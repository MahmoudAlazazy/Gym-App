import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/i18n/count_label.dart';
import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/coach_header.dart';
import '../../../../core/ui/widgets/load_states.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../../../core/ui/widgets/user_avatar.dart';
import '../../../../core/utils/date_labels.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../domain/coach_client.dart';
import '../clients_cubit.dart';
import 'client_detail_screen.dart';

/// The coach's clients, with the one number he acts on: how much each of them
/// trained this week, and whether he owes anyone an answer.
class ClientsScreen extends StatelessWidget {
  const ClientsScreen({super.key, this.controller, this.demo = false});

  final ClientsCubit? controller;
  final bool demo;

  @override
  Widget build(BuildContext context) {
    final controller = this.controller;
    if (controller == null) return _body(context, null);
    return BlocBuilder<ClientsCubit, ClientsState>(
        bloc: controller, builder: (_, __) => _body(context, controller));
  }

  Widget _body(BuildContext context, ClientsCubit? controller) {
    final l = AppLocalizations.of(context);
    final clients = controller?.filtered ?? const <CoachClient>[];
    final busy = controller?.busy ?? false;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 0),
              child: CoachHeader(
                eyebrow: l.navClients,
                title: l.clientsTitle,
                demo: demo,
                trailing: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.hairline),
                  ),
                  child: ScriptText('${controller?.clients.length ?? 0}',
                      style: AppTypography.title.copyWith(
                          fontSize: 15, color: AppColors.textSecondary)),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: _search(context, l, controller),
            ),
            Expanded(child: _content(context, l, controller, clients, busy)),
          ],
        ),
      ),
    );
  }

  Widget _search(
      BuildContext context, AppLocalizations l, ClientsCubit? controller) {
    return TextField(
      onChanged: controller?.search,
      style: AppTypography.label.copyWith(fontSize: 13.5),
      decoration: InputDecoration(
        hintText: l.clientsSearch,
        prefixIcon: const Icon(Icons.search_rounded,
            size: 19, color: AppColors.textDim),
        contentPadding: const EdgeInsets.symmetric(vertical: 13),
      ),
    );
  }

  Widget _content(
    BuildContext context,
    AppLocalizations l,
    ClientsCubit? controller,
    List<CoachClient> clients,
    bool busy,
  ) {
    if (controller?.hasFailed ?? false) {
      return Center(
        child: LoadErrorState(
          title: l.loadErrorTitle,
          message: l.loadErrorBody,
          retryLabel: l.retry,
          onRetry: busy ? null : () => controller?.load(),
        ),
      );
    }
    if (clients.isEmpty) {
      final noClients = (controller?.clients.isEmpty ?? true);
      return Center(
        child: EmptyState(
          icon: Icons.people_outline_rounded,
          title: noClients ? l.clientsTitle : l.noSearchResults,
          body: noClients ? l.clientsEmpty : null,
        ),
      );
    }
    // The roster is read a page at a time: the last row asks for the next one,
    // so a coach with two hundred clients reads the ones he scrolls to.
    return NotificationListener<ScrollNotification>(
      onNotification: (note) {
        if (note.metrics.axis == Axis.vertical &&
            note.metrics.extentAfter < 400 &&
            (controller?.state.hasMore ?? false)) {
          controller?.loadMore();
        }
        return false;
      },
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        itemCount: clients.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (context, index) => _card(context, l, clients[index]),
      ),
    );
  }

  Widget _card(BuildContext context, AppLocalizations l, CoachClient client) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () async {
        await Navigator.of(context).push(
          MaterialPageRoute<void>(
              builder: (_) => ClientDetailScreen(clientId: client.id)),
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
            Stack(
              clipBehavior: Clip.none,
              children: [
                UserAvatar(
                    name: client.name, photoUrl: client.avatarUrl, size: 46),
                if (client.unreadMessages > 0)
                  Positioned(
                    top: -3,
                    right: -3,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 5, vertical: 1.5),
                      decoration: BoxDecoration(
                        color: AppColors.red,
                        borderRadius: BorderRadius.circular(8),
                        border:
                            Border.all(color: AppColors.surface, width: 1.5),
                      ),
                      child: Text('${client.unreadMessages}',
                          style: const TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 9.5,
                              fontWeight: FontWeight.w700,
                              color: Colors.white)),
                    ),
                  ),
              ],
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ScriptText(
                    client.name.isEmpty ? l.clientNoName : client.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.title.copyWith(fontSize: 15.5),
                  ),
                  const SizedBox(height: 4),
                  ScriptText(
                    client.hasProgram
                        ? (client.programTitleIn(l.localeName.startsWith('ar')) ??
                            l.noProgramYet)
                        : l.noProgramYet,
                    // The program name is written by the coach; cutting it with
                    // an ellipsis hides which program the row is. It wraps.
                    maxLines: 2,
                    style: AppTypography.subtitle.copyWith(
                      fontSize: 12,
                      color: client.hasProgram
                          ? AppColors.textSecondary
                          : AppColors.textDim,
                    ),
                  ),
                  if (client.nextSessionOn != null) ...[
                    const SizedBox(height: 5),
                    Row(
                      children: [
                        const Icon(Icons.event_outlined,
                            size: 12, color: AppColors.textDim),
                        const SizedBox(width: 5),
                        Expanded(
                          child: ScriptText(
                            '${DateLabels.day(l, client.nextSessionOn!)} · '
                            '${DateLabels.time(client.nextSessionOn!)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.caption.copyWith(fontSize: 10.5),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 96),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  ScriptText('${client.sessionsThisWeek}',
                      style: AppTypography.screenTitle.copyWith(
                          fontSize: 22,
                          height: 1,
                          fontStyle: FontStyle.normal,
                          color: AppColors.red)),
                  const SizedBox(height: 2),
                  ScriptText(
                      CountLabel.sessionsThisWeek(l, client.sessionsThisWeek),
                      maxLines: 2,
                      textAlign: TextAlign.end,
                      style: AppTypography.caption.copyWith(fontSize: 9.5)),
                  if (client.programWeek != null &&
                      client.programWeeks != null) ...[
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceRaised,
                        borderRadius: BorderRadius.circular(7),
                      ),
                      child: ScriptText(
                        l.weekOfProgram(
                            client.programWeek!, client.programWeeks!),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.caption.copyWith(fontSize: 9.5),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
