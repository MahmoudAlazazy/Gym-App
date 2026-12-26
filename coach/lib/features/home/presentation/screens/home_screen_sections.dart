part of 'home_screen.dart';

extension _HomeScreenSections on HomeScreen {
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
      title: HomeRingAvatar(name: name, size: 34),
      actions: [HomeBell(unread: unread), const SizedBox(width: 12)],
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
