import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:flutter/material.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

import '../../../../core/ui/theme/app_colors.dart';
import '../../../../core/ui/theme/app_typography.dart';
import '../../../../core/ui/widgets/load_states.dart';
import '../../../../core/ui/widgets/script_text.dart';
import '../../../../core/ui/widgets/pull_to_refresh.dart';
import '../../domain/entities/app_notification.dart';
import '../notification_copy.dart';
import '../notification_time.dart';
import '../notifications_cubit.dart';

/// His decisions, in one list: coach application and subscription, approved or
/// refused. The words come from the kind, so an Arabic reader never gets the
/// English fallback the row carries.
class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key, this.controller});

  /// Null means this build has no backend, and the screen says so.
  final NotificationsCubit? controller;

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  @override
  void initState() {
    super.initState();
    widget.controller?.load();
    widget.controller?.watch();
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    if (controller == null) return _body(context);
    // The list is filled by an async read that starts in initState, so the
    // screen has to follow the controller: without this a first load that fails
    // after the first frame left "nothing yet" on screen for ever.
    return BlocBuilder<NotificationsCubit, NotificationsState>(
      bloc: controller,
      builder: (context, _) => _body(context),
    );
  }

  Widget _body(BuildContext context) {
    final l = AppLocalizations.of(context);
    final controller = widget.controller;
    final items = controller?.items ?? const <AppNotification>[];
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 18, 12, 6),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => Navigator.of(context).maybePop(),
                    child: const Icon(Icons.arrow_back,
                        size: 22, color: Colors.white),
                  ),
                  const SizedBox(width: 12),
                  Text(l.notificationsTitle,
                      style: AppTypography.screenTitle
                          .copyWith(fontSize: 24, height: 1.0)),
                  const Spacer(),
                ],
              ),
            ),
            if (controller != null && controller.hasUnread)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
                child: Text(
                    '${controller.unreadCount} ${l.notificationsUnread}',
                    style: AppTypography.caption
                        .copyWith(fontSize: 11.5, color: AppColors.textDim)),
              ),
            Expanded(
              child: controller == null
                  ? EmptyState(
                      icon: Icons.notifications_none_rounded,
                      title: l.notificationsNoBackend,
                    )
                  // A read that failed is not an empty list: it says so, and it
                  // offers the one action that can fix it.
                  : controller.failure != null
                      ? Center(
                          child: LoadErrorState(
                            title: l.loadErrorTitle,
                            message: l.loadErrorBody,
                            retryLabel: l.retry,
                            onRetry: controller.busy ? null : controller.load,
                          ),
                        )
                      : items.isEmpty
                          ? Center(
                              child: EmptyState(
                                icon: Icons.notifications_none_rounded,
                                title: l.notificationsEmptyTitle,
                                body: l.notificationsEmpty,
                              ),
                            )
                          : PullToRefresh(
                              onRefresh: controller.load,
                              child: ListView.separated(
                              physics: const AlwaysScrollableScrollPhysics(),
                              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                              itemCount: items.length,
                              separatorBuilder: (_, __) =>
                                  const SizedBox(height: 10),
                              itemBuilder: (context, i) =>
                                  _tile(l, controller, items[i]),
                            )),
            ),
            if (controller != null && controller.hasUnread)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                child: SizedBox(
                  height: 44,
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: controller.busy
                        ? null
                        : () async {
                            for (final n
                                in items.where((n) => n.isUnread).toList()) {
                              await controller.markRead(n.id);
                            }
                          },
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: AppColors.border),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    child: Text(l.notificationsMarkAllRead,
                        style: AppTypography.label.copyWith(fontSize: 13)),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// A message from the platform is not a decision: it gets its own mark and a
  /// neutral tone, so a glance at the list tells the two apart.
  IconData _iconFor(NotificationKind kind) => switch (kind) {
        NotificationKind.applicationApproved ||
        NotificationKind.subscriptionApproved =>
          Icons.check_circle_outline,
        NotificationKind.applicationRejected ||
        NotificationKind.subscriptionRejected =>
          Icons.cancel_outlined,
        NotificationKind.announcement => Icons.campaign_outlined,
        NotificationKind.unknown => Icons.info_outline,
      };

  Color _toneFor(NotificationKind kind) => switch (kind) {
        NotificationKind.applicationApproved ||
        NotificationKind.subscriptionApproved =>
          AppColors.green,
        NotificationKind.applicationRejected ||
        NotificationKind.subscriptionRejected =>
          AppColors.red,
        NotificationKind.announcement => Colors.white,
        NotificationKind.unknown => AppColors.textDim,
      };

  Widget _tile(AppLocalizations l, NotificationsCubit controller,
      AppNotification n) {
    final copy = NotificationCopy.of(l, n);
    final unread = n.isUnread;
    return GestureDetector(
      onTap: unread ? () => controller.markRead(n.id) : null,
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        decoration: BoxDecoration(
          color: unread ? AppColors.surfaceRaised : AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border:
              Border.all(color: unread ? AppColors.red : AppColors.hairline),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // The unread mark sits at the top of the line, on the right in
            // Arabic, so it is the first thing the eye lands on.
            if (unread)
              Container(
                width: 8,
                height: 8,
                margin: const EdgeInsets.only(top: 5, left: 8),
                decoration: const BoxDecoration(
                    color: AppColors.red, shape: BoxShape.circle),
              ),
            Icon(_iconFor(n.kind), size: 20, color: _toneFor(n.kind)),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // A message reads like a message: the app's heading small and
                  // quiet above, the admin's own words as the content. A decision
                  // reads the other way round, a bold heading with a quiet line
                  // under it.
                  if (n.kind == NotificationKind.announcement) ...[
                    Text(copy.title,
                        style: AppTypography.caption
                            .copyWith(fontSize: 11, color: AppColors.textDim)),
                    const SizedBox(height: 4),
                    // His own words, laid out in the direction he typed them.
                    ScriptText(copy.body ?? '',
                        style: AppTypography.subtitle.copyWith(
                            fontSize: 13.5, height: 1.5, color: Colors.white)),
                  ] else ...[
                    Text(copy.title,
                        style: AppTypography.label.copyWith(
                            fontSize: 13.5, fontWeight: FontWeight.w700)),
                    if (copy.body != null) ...[
                      const SizedBox(height: 3),
                      Text(copy.body!,
                          style: AppTypography.subtitle.copyWith(
                              fontSize: 12,
                              height: 1.45,
                              color: AppColors.textDim)),
                    ],
                  ],
                  const SizedBox(height: 4),
                  Text(notificationTime(l, n.createdAt),
                      style: AppTypography.caption
                          .copyWith(fontSize: 10.5, color: AppColors.textDim)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
