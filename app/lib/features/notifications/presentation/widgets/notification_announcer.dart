import 'dart:async';

import 'package:flutter/material.dart';
import 'package:gym_app/l10n/generated/app_localizations.dart';

import '../../domain/repositories/notification_presenter.dart';
import '../notification_copy.dart';
import '../notifications_controller.dart';

/// Puts a live row on the phone's shade while he is inside the app.
///
/// Without it a decision that lands while the app is open only moves a badge,
/// and he is looking at the workout, not the bell. The controller decides which
/// rows are new, because it is the one holding the list; this widget turns them
/// into words in his language and hands them to the phone. It also opens the
/// live feed, since it is the piece that needs one.
class NotificationAnnouncer extends StatefulWidget {
  const NotificationAnnouncer({
    super.key,
    required this.child,
    this.controller,
    this.presenter,
  });

  final Widget child;

  /// Null in a golden or a demo build, where there is no feed to follow.
  final NotificationsController? controller;

  /// Null when this platform has no notification surface.
  final NotificationPresenter? presenter;

  @override
  State<NotificationAnnouncer> createState() => _NotificationAnnouncerState();
}

class _NotificationAnnouncerState extends State<NotificationAnnouncer> {
  @override
  void initState() {
    super.initState();
    widget.controller?.addListener(_announce);
    widget.controller?.watch();
  }

  @override
  void didUpdateWidget(NotificationAnnouncer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller?.removeListener(_announce);
      widget.controller?.addListener(_announce);
      widget.controller?.watch();
    }
  }

  @override
  void dispose() {
    widget.controller?.removeListener(_announce);
    super.dispose();
  }

  void _announce() {
    final controller = widget.controller;
    final presenter = widget.presenter;
    if (controller == null || presenter == null || !mounted) return;
    final arrivals = controller.takeArrivals();
    if (arrivals.isEmpty) return;
    final l = AppLocalizations.of(context);
    for (final n in arrivals) {
      final copy = NotificationCopy.of(l, n);
      unawaited(
          presenter.present(id: n.id, title: copy.title, body: copy.body));
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
