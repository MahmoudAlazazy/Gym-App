import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/app_scope.dart';
import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/load_states.dart';
import '../../../../core/ui/widgets/user_avatar.dart';
import '../../../../core/utils/app_clock.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../../auth/presentation/session_cubit.dart';
import '../../../clients/domain/coach_client.dart';
import '../../../clients/presentation/screens/client_detail_screen.dart';
import '../../../programs/presentation/screens/program_editor_screen.dart';
import '../../../programs/presentation/screens/program_plans_screen.dart';
import '../../../sessions/presentation/screens/session_editor_screen.dart';
import '../../../sessions/presentation/screens/session_schedule_screen.dart';
import '../home_cubit.dart';
import '../widgets/home_header_widgets.dart';
import '../widgets/home_overview_card.dart';
import '../../../../core/ui/widgets/network_photo.dart';

part 'home_screen_sections.dart';

/// The coach's dashboard, drawn to the reference: his day at the top, the three
/// numbers he opens the app for, the clients he is about to train, and the four
/// things he does most.
///
/// Every number on it is what the server counted on this load. A field the API
/// does not send is simply not drawn: there is no placeholder and no zero where
/// a real value belongs.
class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    this.controller,
    this.session,
    this.demo = false,
    this.onOpenChat,
    this.onOpenClients,
  });

  final HomeCubit? controller;
  final SessionCubit? session;
  final bool demo;
  final VoidCallback? onOpenChat;
  final VoidCallback? onOpenClients;

  @override
  Widget build(BuildContext context) {
    final controller = this.controller;
    if (controller == null) return _body(context, null);
    return BlocBuilder<HomeCubit, HomeState>(
        bloc: controller, builder: (_, __) => _body(context, controller));
  }

  /// The pinned header: the coach's photo and the bell, over the photo band
  /// while it is open and on its own once it collapses. His name is written
  /// once, in the greeting below it.

  // ---------------------------------------------------------------- header

  // ------------------------------------------------------------- the numbers

  Widget _stats(
      BuildContext context, AppLocalizations l, HomeCubit? controller) {
    final total = controller?.totalClients ?? 0;
    final plans = controller?.activePlans ?? 0;
    final adherence = controller?.adherencePct ?? 0;
    // The three cards share one height, which the row cannot work out on its
    // own inside a scrolling list: a stretched row there asks for an infinite
    // height and the whole list below it stops laying out.
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
              child: _statCard(
                  Icons.people_alt_rounded, '$total', l.statTotalClients)),
          const SizedBox(width: 10),
          Expanded(
            child: _statCard(
              Icons.fitness_center_rounded,
              '$plans',
              l.statActivePlans,
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const ProgramPlansScreen()),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
              child: _statCard(Icons.event_available_rounded, '$adherence%',
                  l.statAdherence)),
        ],
      ),
    );
  }

  Widget _statCard(IconData icon, String value, String label,
      {VoidCallback? onTap}) {
    final card = Container(
      padding: const EdgeInsets.fromLTRB(10, 14, 10, 13),
      decoration: BoxDecoration(
        color: const Color(0xFF121212),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.hairline),
      ),
      child: Column(
        children: [
          Icon(icon, size: 20, color: AppColors.red),
          const SizedBox(height: 8),
          Text(value,
              style: AppTypography.stat.copyWith(fontSize: 24, height: 1.05)),
          const SizedBox(height: 5),
          Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 2,
            style: AppTypography.caption
                .copyWith(fontSize: 11, color: AppColors.textSecondary),
          ),
        ],
      ),
    );
    if (onTap == null) return card;
    return GestureDetector(
        onTap: onTap, behavior: HitTestBehavior.opaque, child: card);
  }

  // ---------------------------------------------------------------- the day

  // -------------------------------------------------------------- the clients

  Widget _clients(
      BuildContext context, AppLocalizations l, HomeCubit? controller) {
    final clients = controller?.topClients ?? const <CoachClient>[];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(width: 3, height: 15, color: AppColors.red),
            const SizedBox(width: 8),
            Text(l.yourClients,
                style: AppTypography.sectionTitle.copyWith(fontSize: 15)),
            const Spacer(),
            GestureDetector(
              onTap: onOpenClients,
              behavior: HitTestBehavior.opaque,
              child: Row(
                children: [
                  Text(l.viewAll,
                      style: AppTypography.caption
                          .copyWith(fontSize: 12, color: AppColors.red)),
                  const Icon(Icons.chevron_right_rounded,
                      size: 16, color: AppColors.red),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (clients.isEmpty)
          Text(l.clientsEmpty,
              style: AppTypography.caption.copyWith(fontSize: 12, height: 1.5))
        else
          Row(
            children: [
              for (var i = 0; i < clients.length; i++) ...[
                if (i > 0) const SizedBox(width: 10),
                Expanded(child: _clientCell(context, l, clients[i])),
              ],
              for (var i = clients.length; i < 4; i++) ...[
                const SizedBox(width: 10),
                const Expanded(child: SizedBox()),
              ],
            ],
          ),
      ],
    );
  }

  Widget _clientCell(
      BuildContext context, AppLocalizations l, CoachClient client) {
    final arabic = Localizations.localeOf(context).languageCode == 'ar';
    final name = (client.fullName ?? '').trim();
    final plan =
        client.planNameIn(arabic) ?? client.programTitleIn(arabic) ?? '';
    return GestureDetector(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
            builder: (_) => ClientDetailScreen(clientId: client.id)),
      ),
      behavior: HitTestBehavior.opaque,
      child: Column(
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                padding: const EdgeInsets.all(1.5),
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                      colors: [Color(0x99E6171F), Color(0x227A0C11)]),
                ),
                child: _clientPhoto(context, name, client.avatarUrl),
              ),
              Positioned(
                bottom: 1,
                right: 1,
                child: Container(
                  width: 11,
                  height: 11,
                  decoration: BoxDecoration(
                    color: AppColors.greenBright,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.background, width: 2),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),
          Text(
            name.isEmpty ? l.clientNoName : name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: AppTypography.caption.copyWith(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary),
          ),
          if (plan.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              plan,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: AppTypography.caption
                  .copyWith(fontSize: 10, color: AppColors.greenBright),
            ),
          ],
        ],
      ),
    );
  }

  /// The client's own photo. The initial is only the fallback when the row has
  /// no picture, never the way a client is drawn by default.
  Widget _clientPhoto(BuildContext context, String name, String? url) {
    final fallback = UserAvatar(name: name.isEmpty ? '?' : name, size: 52);
    if (url == null || url.isEmpty) return fallback;
    return ClipOval(
      child: NetworkPhoto(
        url: url,
        width: 52,
        height: 52,
        fit: BoxFit.cover,
        // Drawn at 52: decoding at the size it was uploaded holds megabytes of
        // pixels for a thumbnail. `UserAvatar` already follows this rule.
        decodeWidth: (52 * MediaQuery.of(context).devicePixelRatio).round(),
        placeholder: fallback,
        fallback: fallback,
      ),
    );
  }

  // ------------------------------------------------------------ the shortcuts

  Widget _actions(
      BuildContext context, AppLocalizations l, HomeCubit? controller) {
    final scope = AppScope.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(width: 3, height: 15, color: AppColors.red),
            const SizedBox(width: 8),
            Text(l.quickActions,
                style: AppTypography.sectionTitle.copyWith(fontSize: 15)),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: HomeActionTile(
                Icons.assignment_outlined,
                l.quickCreatePlan,
                () async {
                  await Navigator.of(context).push(
                    MaterialPageRoute<void>(
                        builder: (_) => const ProgramEditorScreen()),
                  );
                  await controller?.load();
                },
              ),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: HomeActionTile(
                Icons.fitness_center_rounded,
                l.quickAddExercise,
                () async {
                  await Navigator.of(context).push(
                    MaterialPageRoute<void>(
                        builder: (_) => const SessionEditorScreen()),
                  );
                  await controller?.load();
                },
              ),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: HomeActionTile(
                Icons.groups_rounded,
                l.quickManageClients,
                () => onOpenClients?.call(),
              ),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: HomeActionTile(
                Icons.chat_bubble_rounded,
                l.quickChatLabel,
                () => onOpenChat?.call(),
              ),
            ),
          ],
        ),
        if (scope.demo) const SizedBox.shrink(),
      ],
    );
  }

  // ---------------------------------------------------------------- the banner

}
