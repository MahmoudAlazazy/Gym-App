import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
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
import '../widgets/home_overview_card.dart';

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

  Widget _body(BuildContext context, HomeCubit? controller) {
    final l = AppLocalizations.of(context);
    final profile = session?.profile;
    final name = (profile?.fullName ?? '').trim();

    // The band and the header are one pinned app bar: the photo, the name, the
    // verified mark and the bell stay on screen however far the coach scrolls,
    // and the greeting collapses into that bar instead of scrolling away with
    // the picture.
    return Scaffold(
      backgroundColor: AppColors.background,
      body: RefreshIndicator(
        color: AppColors.red,
        backgroundColor: AppColors.surface,
        onRefresh: () async => controller?.load(),
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            _appBar(context, l, controller, name),
            if (controller?.hasFailed ?? false)
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
                sliver: SliverToBoxAdapter(
                  child: LoadErrorState(
                    title: l.loadErrorTitle,
                    message: l.loadErrorBody,
                    retryLabel: l.retry,
                    onRetry: (controller?.busy ?? false) ? null : () => controller?.load(),
                  ),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 20),
                sliver: SliverList.list(
                  children: [
                    _stats(context, l, controller),
                    const SizedBox(height: 12),
                    HomeOverviewCard(
                      today: controller?.today ?? const [],
                      minutes: controller?.estimatedMinutes ?? 0,
                      next: controller?.next,
                      onSchedule: () async {
                        await Navigator.of(context).push(
                          MaterialPageRoute<void>(
                              builder: (_) => const SessionScheduleScreen()),
                        );
                        // A booked session is a number on this screen: today's
                        // list, the next one, and the adherence it will feed.
                        await controller?.load();
                      },
                    ),
                    const SizedBox(height: 14),
                    _clients(context, l, controller),
                    const SizedBox(height: 14),
                    _actions(context, l, controller),
                    const SizedBox(height: 14),
                    _banner(context, l),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// The pinned header: the coach's photo and the bell, over the photo band
  /// while it is open and on its own once it collapses. His name is written
  /// once, in the greeting below it.
  Widget _appBar(BuildContext context, AppLocalizations l, HomeCubit? controller, String name) {
    final hour = AppClock.now().hour;
    // Morning starts at 5, not at midnight: a coach opening the app at 2 in the
    // morning is still in his evening, and "Good Morning" there reads wrong.
    final greeting = (hour >= 5 && hour < 12)
        ? l.homeMorning
        : (hour >= 12 && hour < 18 ? l.homeAfternoon : l.homeEvening);
    final unread = controller?.unreadMessages ?? 0;

    return SliverAppBar(
      pinned: true,
      expandedHeight: 208,
      toolbarHeight: 58,
      elevation: 0,
      scrolledUnderElevation: 0,
      backgroundColor: AppColors.background,
      surfaceTintColor: Colors.transparent,
      automaticallyImplyLeading: false,
      // The bar carries the coach's photo and the bell only: his name reads
      // once, in the greeting under it, rather than twice on one screen.
      titleSpacing: 16,
      title: _ringAvatar(name, size: 34),
      actions: [_bell(context, unread), const SizedBox(width: 12)],
      flexibleSpace: FlexibleSpaceBar(
        collapseMode: CollapseMode.parallax,
        background: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset('assets/images/home_coach.jpg', fit: BoxFit.cover, alignment: Alignment.topCenter),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xE6050505), Color(0x99050505), Color(0xFF050505)],
                  stops: [0.0, 0.55, 1.0],
                ),
              ),
            ),
            SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 64, 16, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('$greeting \u{1F44B}',
                        style: AppTypography.subtitle.copyWith(fontSize: 17, color: const Color(0xFFEDEDED))),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            name.isEmpty ? l.homeTitle : '$name!',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.screenTitleFor(Directionality.of(context)).copyWith(fontSize: 34),
                          ),
                        ),
                        const SizedBox(width: 6),
                        const Icon(Icons.verified, size: 19, color: AppColors.red),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------- header

  Widget _bell(BuildContext context, int unread) {
    return Container(
      width: 42,
      height: 42,
      decoration: BoxDecoration(
        color: const Color(0x66111111),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: AppColors.hairlineStrong),
      ),
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          const Icon(Icons.notifications_none_rounded,
              size: 21, color: AppColors.textPrimary),
          if (unread > 0)
            Positioned(
              top: -5,
              right: -5,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                constraints: const BoxConstraints(minWidth: 17),
                decoration: BoxDecoration(
                    color: AppColors.red,
                    borderRadius: BorderRadius.circular(9)),
                child: Text(
                  unread > 99 ? '99+' : '$unread',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 9.5,
                      fontWeight: FontWeight.w700,
                      color: Colors.white),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _ringAvatar(String name, {double size = 44}) {
    return Container(
      padding: const EdgeInsets.all(2),
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(colors: [AppColors.red, Color(0xFF7A0C11)]),
      ),
      child: Container(
        padding: const EdgeInsets.all(2),
        decoration: const BoxDecoration(
            shape: BoxShape.circle, color: AppColors.background),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            UserAvatar(name: name.isEmpty ? 'C' : name, size: size - 8),
            Positioned(
              bottom: 0,
              right: 0,
              child: Container(
                width: size * 0.26,
                height: size * 0.26,
                decoration: BoxDecoration(
                  color: AppColors.greenBright,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.background, width: 2),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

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
      child: CachedNetworkImage(
        imageUrl: url,
        width: 52,
        height: 52,
        fit: BoxFit.cover,
        // Drawn at 52: decoding at the size it was uploaded holds megabytes of
        // pixels for a thumbnail. `UserAvatar` already follows this rule.
        memCacheWidth: (52 * MediaQuery.of(context).devicePixelRatio).round(),
        placeholder: (context, url) => fallback,
        errorWidget: (context, url, error) => fallback,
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
              child: _actionTile(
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
              child: _actionTile(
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
              child: _actionTile(
                Icons.groups_rounded,
                l.quickManageClients,
                () => onOpenClients?.call(),
              ),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: _actionTile(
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

  Widget _actionTile(IconData icon, String label, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        // Tall enough for two lines of a wrapped label: a shortcut that reads
        // "Manage C…" tells the coach nothing.
        height: 86,
        padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 8),
        decoration: BoxDecoration(
          color: const Color(0xFF121212),
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: AppColors.hairline),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 20, color: AppColors.red),
            const SizedBox(height: 7),
            Flexible(
              child: Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 2,
                softWrap: true,
                style: AppTypography.caption.copyWith(
                    fontSize: 9.5,
                    height: 1.25,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------- the banner

  Widget _banner(BuildContext context, AppLocalizations l) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: SizedBox(
        height: 128,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset('assets/images/coach_card.jpg',
                fit: BoxFit.cover, alignment: Alignment.centerLeft),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  colors: [Color(0xCC050505), Color(0xF2050505)],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    l.bannerTitle,
                    textAlign: TextAlign.end,
                    style: AppTypography.title
                        .copyWith(fontSize: 16, color: AppColors.textPrimary),
                  ),
                  const SizedBox(height: 10),
                  GestureDetector(
                    onTap: () => onOpenClients?.call(),
                    behavior: HitTestBehavior.opaque,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                            colors: [Color(0xFFF01A22), Color(0xFFC91521)]),
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(l.bannerCta,
                              style: const TextStyle(
                                  fontFamily: 'Inter',
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white)),
                          const SizedBox(width: 4),
                          const Icon(Icons.chevron_right_rounded,
                              size: 15, color: Colors.white),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
